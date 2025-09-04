import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state_provider.dart';
import '../widgets/advanced_webview.dart';
import '../widgets/loading_overlay.dart';
import '../widgets/error_widget.dart';

class AnimatedWebView extends StatefulWidget {
  final String initialUrl;
  final Function(String)? onUrlChanged;
  final Function(String)? onPageFinished;
  final Function(String)? onPageStarted;
  final Function(String)? onError;

  const AnimatedWebView({
    super.key,
    required this.initialUrl,
    this.onUrlChanged,
    this.onPageFinished,
    this.onPageStarted,
    this.onError,
  });

  @override
  State<AnimatedWebView> createState() => _AnimatedWebViewState();
}

class _AnimatedWebViewState extends State<AnimatedWebView>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late AnimationController _scaleController;
  late AnimationController _pulseController;
  
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _pulseAnimation;

  bool _isLoading = true;
  bool _hasError = false;
  String _currentUrl = '';
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _loadInitialUrl();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    _scaleController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _initializeAnimations() {
    // Fade animation for content transitions
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    ));

    // Slide animation for page transitions
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(1.0, 0.0),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    ));

    // Scale animation for loading states
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _scaleController,
      curve: Curves.elasticOut,
    ));

    // Pulse animation for loading indicators
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(
      begin: 0.5,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    // Start pulse animation
    _pulseController.repeat(reverse: true);
  }

  Future<void> _loadInitialUrl() async {
    _setLoading(true);
    _clearError();
    
    // Start animations
    _fadeController.forward();
    _slideController.forward();
    _scaleController.forward();
    
    // Simulate loading delay for smooth animation
    await Future.delayed(const Duration(milliseconds: 500));
    
    _setLoading(false);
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
      
      // Animate error state
      _scaleController.forward();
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

  void _onUrlChanged(String url) {
    setState(() {
      _currentUrl = url;
    });
    
    // Animate URL change
    _fadeController.reset();
    _fadeController.forward();
    
    widget.onUrlChanged?.call(url);
  }

  void _onPageFinished(String url) {
    _setLoading(false);
    
    // Animate page finish
    _scaleController.forward();
    
    widget.onPageFinished?.call(url);
  }

  void _onPageStarted(String url) {
    _setLoading(true);
    _clearError();
    
    // Animate page start
    _fadeController.reset();
    _fadeController.forward();
    
    widget.onPageStarted?.call(url);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppStateProvider>(
      builder: (context, appState, child) {
        return Stack(
          children: [
            // Main content with animations
            AnimatedBuilder(
              animation: _fadeAnimation,
              builder: (context, child) {
                return FadeTransition(
                  opacity: _fadeAnimation,
                  child: SlideTransition(
                    position: _slideAnimation,
                    child: ScaleTransition(
                      scale: _scaleAnimation,
                      child: _buildContent(),
                    ),
                  ),
                );
              },
            ),
            
            // Loading overlay with pulse animation
            if (_isLoading)
              AnimatedBuilder(
                animation: _pulseAnimation,
                builder: (context, child) {
                  return Opacity(
                    opacity: _pulseAnimation.value,
                    child: const LoadingOverlay(
                      message: 'Loading page...',
                    ),
                  );
                },
              ),
            
            // Error overlay with bounce animation
            if (_hasError)
              AnimatedBuilder(
                animation: _scaleAnimation,
                builder: (context, child) {
                  return ScaleTransition(
                    scale: _scaleAnimation,
                    child: CustomErrorWidget(
                      message: _errorMessage,
                      onRetry: () {
                        _clearError();
                        _loadInitialUrl();
                      },
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }

  Widget _buildContent() {
    if (_hasError) {
      return const SizedBox.shrink();
    }

    return AdvancedWebView(
      initialUrl: widget.initialUrl,
      onUrlChanged: _onUrlChanged,
      onPageFinished: _onPageFinished,
      onPageStarted: _onPageStarted,
      onError: _handleError,
    );
  }
}
