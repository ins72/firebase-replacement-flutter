import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_offline/flutter_offline.dart';

import '../services/cache_service.dart';
import '../services/config_service.dart';
import '../utils/performance_monitor.dart';
import '../widgets/loading_overlay.dart';
import '../widgets/error_widget.dart';

class AdvancedWebView extends StatefulWidget {
  final String initialUrl;
  final Function(String)? onUrlChanged;
  final Function(String)? onPageFinished;
  final Function(String)? onPageStarted;
  final Function(String)? onError;

  const AdvancedWebView({
    super.key,
    required this.initialUrl,
    this.onUrlChanged,
    this.onPageFinished,
    this.onPageStarted,
    this.onError,
  });

  @override
  State<AdvancedWebView> createState() => _AdvancedWebViewState();
}

class _AdvancedWebViewState extends State<AdvancedWebView> {
  late final WebViewController _controller;
  bool _isLoading = true;
  bool _hasError = false;
  String _currentUrl = '';
  String _errorMessage = '';
  int _retryCount = 0;
  Timer? _timeoutTimer;
  StreamSubscription<ConnectivityResult>? _connectivitySubscription;

  @override
  void initState() {
    super.initState();
    _initializeWebView();
    _setupConnectivityListener();
  }

  @override
  void dispose() {
    _timeoutTimer?.cancel();
    _connectivitySubscription?.cancel();
    super.dispose();
  }

  void _initializeWebView() {
    late final PlatformWebViewControllerCreationParams params;
    if (WebViewPlatform.instance is WebKitWebViewPlatform) {
      params = WebKitWebViewControllerCreationParams(
        allowsInlineMediaPlayback: true,
        mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
      );
    } else {
      params = const PlatformWebViewControllerCreationParams();
    }

    _controller = WebViewController.fromPlatformCreationParams(params);

    _setupWebView();
    _loadInitialUrl();
  }

  void _setupWebView() {
    final config = ConfigService.instance;
    
    _controller
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: _onProgress,
          onPageStarted: _onPageStarted,
          onPageFinished: _onPageFinished,
          onWebResourceError: _onWebResourceError,
          onNavigationRequest: _onNavigationRequest,
        ),
      )
      ..setUserAgent(config.getUserAgent())
      ..addJavaScriptChannel(
        'FlutterChannel',
        onMessageReceived: _onJavaScriptMessage,
      );

    // Platform-specific configurations
    if (_controller.platform is AndroidWebViewController) {
      final androidController = _controller.platform as AndroidWebViewController;
      androidController
        ..setMediaPlaybackRequiresUserGesture(false)
        ..setOnShowFileSelector(_onShowFileSelector)
        ..setOnPermissionRequest(_onPermissionRequest);
    }

    if (_controller.platform is WebKitWebViewController) {
      final webKitController = _controller.platform as WebKitWebViewController;
      webKitController.setAllowsBackForwardNavigationGestures(true);
    }
  }

  void _loadInitialUrl() async {
    try {
      _setLoading(true);
      _clearError();
      
      // Check if content is cached
      final cachedContent = await CacheService.instance.getCachedContent(widget.initialUrl);
      if (cachedContent != null) {
        await _controller.loadHtmlString(cachedContent, baseUrl: widget.initialUrl);
        _setLoading(false);
        return;
      }

      // Load from network
      await _loadUrlWithRetry(widget.initialUrl);
    } catch (e) {
      _handleError('Failed to load URL: $e');
    }
  }

  Future<void> _loadUrlWithRetry(String url) async {
    final config = ConfigService.instance;
    final maxRetries = config.getRetryAttempts();
    
    for (int attempt = 0; attempt <= maxRetries; attempt++) {
      try {
        _retryCount = attempt;
        
        // Set timeout
        _setTimeout();
        
        // Load URL
        await _controller.loadRequest(Uri.parse(url));
        return;
      } catch (e) {
        if (attempt == maxRetries) {
          _handleError('Failed to load after $maxRetries attempts: $e');
        } else {
          await Future.delayed(Duration(seconds: (attempt + 1) * 2));
        }
      }
    }
  }

  void _setTimeout() {
    _timeoutTimer?.cancel();
    final config = ConfigService.instance;
    final timeout = config.getTimeout();
    
    _timeoutTimer = Timer(Duration(milliseconds: timeout), () {
      if (_isLoading) {
        _handleError('Request timeout after ${timeout}ms');
      }
    });
  }

  void _setupConnectivityListener() {
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((result) {
      if (result != ConnectivityResult.none && _hasError) {
        // Retry loading when connection is restored
        _loadUrlWithRetry(_currentUrl.isNotEmpty ? _currentUrl : widget.initialUrl);
      }
    });
  }

  void _onProgress(int progress) {
    if (progress == 100) {
      _setLoading(false);
      _timeoutTimer?.cancel();
    }
  }

  void _onPageStarted(String url) {
    _setLoading(true);
    _clearError();
    _currentUrl = url;
    widget.onPageStarted?.call(url);
  }

  void _onPageFinished(String url) async {
    _setLoading(false);
    _timeoutTimer?.cancel();
    _currentUrl = url;
    
    // Cache the page content
    await _cachePageContent(url);
    
    widget.onPageFinished?.call(url);
    widget.onUrlChanged?.call(url);
  }

  void _onWebResourceError(WebResourceError error) {
    _handleError('Web resource error: ${error.description}');
  }

  NavigationDecision _onNavigationRequest(NavigationRequest request) {
    final url = request.url;
    
    // Check if URL is allowed
    if (!ConfigService.instance.isUrlAllowed(url)) {
      _handleError('URL not allowed: $url');
      return NavigationDecision.prevent;
    }
    
    return NavigationDecision.navigate;
  }

  void _onJavaScriptMessage(JavaScriptMessage message) {
    try {
      final data = json.decode(message.message);
      _handleJavaScriptMessage(data);
    } catch (e) {
      print('Error parsing JavaScript message: $e');
    }
  }

  void _handleJavaScriptMessage(Map<String, dynamic> data) {
    final String? action = data['action'];
    
    switch (action) {
      case 'navigate':
        final String? url = data['url'];
        if (url != null) {
          _loadUrlWithRetry(url);
        }
        break;
      case 'reload':
        _reload();
        break;
      case 'goBack':
        _goBack();
        break;
      case 'goForward':
        _goForward();
        break;
    }
  }

  Future<void> _cachePageContent(String url) async {
    try {
      // Get page content (this is a simplified approach)
      // In a real implementation, you might need to use a different method
      // to get the actual HTML content
      final content = await _controller.runJavaScriptReturningResult('document.documentElement.outerHTML');
      
      if (content != null) {
        await CacheService.instance.cacheWebContent(
          url,
          content.toString(),
          {'content-type': 'text/html'},
        );
      }
    } catch (e) {
      print('Error caching page content: $e');
    }
  }

  void _setLoading(bool loading) {
    if (mounted) {
      setState(() {
        _isLoading = loading;
      });
    }
  }

  void _handleError(String message) {
    if (mounted) {
      setState(() {
        _hasError = true;
        _errorMessage = message;
        _isLoading = false;
      });
      _timeoutTimer?.cancel();
      widget.onError?.call(message);
    }
  }

  void _clearError() {
    if (mounted) {
      setState(() {
        _hasError = false;
        _errorMessage = '';
      });
    }
  }

  Future<void> _reload() async {
    _loadUrlWithRetry(_currentUrl.isNotEmpty ? _currentUrl : widget.initialUrl);
  }

  Future<void> _goBack() async {
    if (await _controller.canGoBack()) {
      await _controller.goBack();
    }
  }

  Future<void> _goForward() async {
    if (await _controller.canGoForward()) {
      await _controller.goForward();
    }
  }

  Future<void> _onShowFileSelector(WebViewFileSelectorParams params) async {
    // Handle file selection
    // This would typically open a file picker
  }

  Future<void> _onPermissionRequest(PermissionRequest request) async {
    // Handle permission requests
    // This would typically show a permission dialog
  }

  @override
  Widget build(BuildContext context) {
    return OfflineBuilder(
      connectivityBuilder: (context, connectivity, child) {
        final isOffline = connectivity == ConnectivityResult.none;
        
        return Stack(
          children: [
            if (!_hasError)
              WebViewWidget(controller: _controller)
            else
              CustomErrorWidget(
                message: _errorMessage,
                onRetry: _reload,
                isOffline: isOffline,
              ),
            
            if (_isLoading)
              const LoadingOverlay(),
            
            if (isOffline && !_hasError)
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: OfflineBanner(),
              ),
          ],
        );
      },
      child: const SizedBox.shrink(),
    );
  }
}

class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Colors.orange,
      child: const Row(
        children: [
          Icon(Icons.wifi_off, color: Colors.white, size: 16),
          SizedBox(width: 8),
          Text(
            'You are offline',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
