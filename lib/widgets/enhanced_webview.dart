import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:permission_handler/permission_handler.dart';

import '../services/advanced_cache_service.dart';
import '../services/config_service.dart';
import '../utils/logger.dart';
import '../utils/error_handler.dart';
import '../utils/security_validator.dart';
import '../utils/accessibility_helper.dart';
import '../widgets/loading_overlay.dart';
import '../widgets/error_widget.dart';

class EnhancedWebView extends StatefulWidget {
  final String initialUrl;
  final Function(String)? onUrlChanged;
  final Function(String)? onPageFinished;
  final Function(String)? onPageStarted;
  final Function(String)? onError;
  final Function(String)? onTitleChanged;
  final Function(int)? onProgressChanged;
  final Function(bool)? onLoadingChanged;

  const EnhancedWebView({
    super.key,
    required this.initialUrl,
    this.onUrlChanged,
    this.onPageFinished,
    this.onPageStarted,
    this.onError,
    this.onTitleChanged,
    this.onProgressChanged,
    this.onLoadingChanged,
  });

  @override
  State<EnhancedWebView> createState() => _EnhancedWebViewState();
}

class _EnhancedWebViewState extends State<EnhancedWebView> {
  late final WebViewController _controller;
  bool _isLoading = true;
  bool _hasError = false;
  String _currentUrl = '';
  String _currentTitle = '';
  String _errorMessage = '';
  int _progress = 0;
  int _retryCount = 0;
  Timer? _timeoutTimer;
  StreamSubscription<ConnectivityResult>? _connectivitySubscription;
  final SecurityValidator _securityValidator = SecurityValidator.instance;
  final AdvancedCacheService _cacheService = AdvancedCacheService.instance;

  @override
  void initState() {
    super.initState();
    _initializeWebView();
    _setupConnectivityListener();
    _loadInitialUrl();
  }

  @override
  void dispose() {
    _timeoutTimer?.cancel();
    _connectivitySubscription?.cancel();
    super.dispose();
  }

  void _initializeWebView() {
    late final PlatformWebViewControllerCreationParams params;
    if (WebViewPlatform.instance is WebKitWebViewController) {
      params = WebKitWebViewControllerCreationParams(
        allowsInlineMediaPlayback: true,
        mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
      );
    } else {
      params = const PlatformWebViewControllerCreationParams();
    }

    _controller = WebViewController.fromPlatformCreationParams(params);
    _setupWebView();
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
        ..setOnPermissionRequest(_onPermissionRequest)
        ..setOnGeolocationPermissionsShowPrompt(_onGeolocationPermissionsShowPrompt)
        ..setOnConsoleMessage(_onConsoleMessage);
    }

    if (_controller.platform is WebKitWebViewController) {
      final webKitController = _controller.platform as WebKitWebViewController;
      webKitController
        ..setAllowsBackForwardNavigationGestures(true)
        ..setOnNavigationResponse(_onNavigationResponse);
    }
  }

  void _setupConnectivityListener() {
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((result) {
      if (result != ConnectivityResult.none && _hasError) {
        _retryLoading();
      }
    });
  }

  Future<void> _loadInitialUrl() async {
    try {
      _setLoading(true);
      _clearError();
      
      // Validate URL security
      final securityResult = _securityValidator.validateUrl(widget.initialUrl);
      if (!securityResult.isValid) {
        _handleError('Security validation failed: ${securityResult.reason}');
        return;
      }

      // Check cache first
      final cachedContent = await _cacheService.getCachedContent(widget.initialUrl);
      if (cachedContent != null) {
        Logger.instance.logCacheEvent('Cache hit', data: {'url': widget.initialUrl});
        await _controller.loadHtmlString(cachedContent, baseUrl: widget.initialUrl);
        _setLoading(false);
        return;
      }

      // Load from network
      await _loadUrlWithRetry(widget.initialUrl);
    } catch (e) {
      ErrorHandler.handleWebViewError(widget.initialUrl, e);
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

  void _onProgress(int progress) {
    _progress = progress;
    widget.onProgressChanged?.call(progress);
    
    if (progress == 100) {
      _setLoading(false);
      _timeoutTimer?.cancel();
    }
  }

  void _onPageStarted(String url) {
    _setLoading(true);
    _clearError();
    _currentUrl = url;
    _progress = 0;
    
    Logger.instance.logWebViewEvent('Page started', data: {'url': url});
    widget.onPageStarted?.call(url);
  }

  void _onPageFinished(String url) async {
    _setLoading(false);
    _timeoutTimer?.cancel();
    _currentUrl = url;
    
    // Get page title
    try {
      final title = await _controller.getTitle();
      if (title != null && title.isNotEmpty) {
        _currentTitle = title;
        widget.onTitleChanged?.call(title);
      }
    } catch (e) {
      Logger.instance.warning('Failed to get page title', error: e);
    }
    
    // Cache the page content
    await _cachePageContent(url);
    
    Logger.instance.logWebViewEvent('Page finished', data: {'url': url, 'title': _currentTitle});
    widget.onPageFinished?.call(url);
    widget.onUrlChanged?.call(url);
  }

  void _onWebResourceError(WebResourceError error) {
    ErrorHandler.handleWebViewError(_currentUrl, error);
    _handleError('Web resource error: ${error.description}');
  }

  NavigationDecision _onNavigationRequest(NavigationRequest request) {
    final url = request.url;
    
    // Validate URL security
    final securityResult = _securityValidator.validateUrl(url);
    if (!securityResult.isValid) {
      _handleError('Navigation blocked: ${securityResult.reason}');
      return NavigationDecision.prevent;
    }
    
    // Check if URL is allowed
    if (!ConfigService.instance.isUrlAllowed(url)) {
      _handleError('URL not allowed: $url');
      return NavigationDecision.prevent;
    }
    
    Logger.instance.logWebViewEvent('Navigation request', data: {'url': url});
    return NavigationDecision.navigate;
  }

  void _onJavaScriptMessage(JavaScriptMessage message) {
    try {
      final data = json.decode(message.message);
      _handleJavaScriptMessage(data);
    } catch (e) {
      Logger.instance.warning('Failed to parse JavaScript message', error: e);
    }
  }

  void _handleJavaScriptMessage(Map<String, dynamic> data) {
    final String? action = data['action'];
    
    Logger.instance.logWebViewEvent('JavaScript message', data: data);
    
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
      case 'getTitle':
        _getTitle();
        break;
      case 'getUrl':
        _getUrl();
        break;
      case 'scrollToTop':
        _scrollToTop();
        break;
      case 'scrollToBottom':
        _scrollToBottom();
        break;
    }
  }

  Future<void> _cachePageContent(String url) async {
    try {
      // Get page content
      final content = await _controller.runJavaScriptReturningResult('document.documentElement.outerHTML');
      
      if (content != null) {
        final contentString = content.toString();
        
        // Validate content security
        final securityResult = _securityValidator.validateContent(contentString, 'text/html');
        if (!securityResult.isValid) {
          Logger.instance.warning('Content security validation failed', data: {
            'url': url,
            'reason': securityResult.reason,
          });
          return;
        }
        
        // Cache the content
        await _cacheService.cacheContent(
          url,
          contentString,
          {'content-type': 'text/html'},
        );
        
        Logger.instance.logCacheEvent('Page content cached', data: {'url': url});
      }
    } catch (e) {
      Logger.instance.warning('Failed to cache page content', error: e);
    }
  }

  void _setLoading(bool loading) {
    if (mounted) {
      setState(() {
        _isLoading = loading;
      });
      widget.onLoadingChanged?.call(loading);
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
      
      Logger.instance.error('WebView error', data: {'message': message, 'url': _currentUrl});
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

  Future<void> _retryLoading() async {
    _clearError();
    await _loadUrlWithRetry(_currentUrl.isNotEmpty ? _currentUrl : widget.initialUrl);
  }

  Future<void> _reload() async {
    await _controller.reload();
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

  Future<void> _getTitle() async {
    try {
      final title = await _controller.getTitle();
      if (title != null) {
        _currentTitle = title;
        widget.onTitleChanged?.call(title);
      }
    } catch (e) {
      Logger.instance.warning('Failed to get title', error: e);
    }
  }

  Future<void> _getUrl() async {
    try {
      final url = await _controller.currentUrl();
      if (url != null) {
        _currentUrl = url;
        widget.onUrlChanged?.call(url);
      }
    } catch (e) {
      Logger.instance.warning('Failed to get URL', error: e);
    }
  }

  Future<void> _scrollToTop() async {
    await _controller.runJavaScript('window.scrollTo(0, 0);');
  }

  Future<void> _scrollToBottom() async {
    await _controller.runJavaScript('window.scrollTo(0, document.body.scrollHeight);');
  }

  Future<void> _onShowFileSelector(WebViewFileSelectorParams params) async {
    // Handle file selection
    Logger.instance.info('File selector requested', data: {
      'mode': params.mode.toString(),
      'acceptTypes': params.acceptTypes,
    });
  }

  Future<void> _onPermissionRequest(PermissionRequest request) async {
    // Handle permission requests
    Logger.instance.info('Permission requested', data: {
      'resources': request.resources,
    });
    
    // Grant or deny permissions based on app settings
    // This would typically show a permission dialog
  }

  Future<void> _onGeolocationPermissionsShowPrompt(GeolocationPermissionRequest request) async {
    // Handle geolocation permission requests
    Logger.instance.info('Geolocation permission requested', data: {
      'origin': request.origin,
    });
  }

  void _onConsoleMessage(JavaScriptConsoleMessage message) {
    // Handle console messages
    Logger.instance.info('Console message', data: {
      'level': message.level.toString(),
      'message': message.message,
    });
  }

  Future<NavigationResponsePolicy> _onNavigationResponse(NavigationResponse response) async {
    // Handle navigation responses
    Logger.instance.info('Navigation response', data: {
      'url': response.uri.toString(),
      'isForMainFrame': response.isForMainFrame,
    });
    
    return NavigationResponsePolicy.allow;
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        if (!_hasError)
          AccessibilityHelper.instance.buildAccessibleWebView(
            url: _currentUrl,
            child: WebViewWidget(controller: _controller),
          )
        else
          AccessibilityHelper.instance.buildAccessibleErrorWidget(
            message: _errorMessage,
            onRetry: _retryLoading,
            isOffline: _connectivitySubscription != null,
          ),
        
        if (_isLoading)
          AccessibilityHelper.instance.buildAccessibleLoadingWidget(
            message: 'Loading page...',
            progress: _progress / 100.0,
          ),
      ],
    );
  }
}
