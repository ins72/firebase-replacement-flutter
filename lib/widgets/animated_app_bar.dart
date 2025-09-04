import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state_provider.dart';

class AnimatedAppBar extends StatefulWidget implements PreferredSizeWidget {
  final String url;
  final Function(String)? onUrlChanged;
  final VoidCallback? onSettingsPressed;
  final VoidCallback? onMenuPressed;

  const AnimatedAppBar({
    super.key,
    required this.url,
    this.onUrlChanged,
    this.onSettingsPressed,
    this.onMenuPressed,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  State<AnimatedAppBar> createState() => _AnimatedAppBarState();
}

class _AnimatedAppBarState extends State<AnimatedAppBar>
    with TickerProviderStateMixin {
  late AnimationController _slideController;
  late AnimationController _fadeController;
  late AnimationController _pulseController;
  
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<double> _pulseAnimation;

  final TextEditingController _urlController = TextEditingController();
  bool _isEditingUrl = false;
  bool _isSecure = false;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _updateUrl(widget.url);
  }

  @override
  void didUpdateWidget(AnimatedAppBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _updateUrl(widget.url);
    }
  }

  @override
  void dispose() {
    _slideController.dispose();
    _fadeController.dispose();
    _pulseController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  void _initializeAnimations() {
    // Slide animation for URL bar
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.0, -1.0),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    ));

    // Fade animation for content
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    ));

    // Pulse animation for loading states
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    // Start animations
    _slideController.forward();
    _fadeController.forward();
  }

  void _updateUrl(String url) {
    _urlController.text = url;
    _isSecure = url.startsWith('https');
    
    // Animate URL update
    _slideController.reset();
    _slideController.forward();
  }

  void _startEditingUrl() {
    setState(() {
      _isEditingUrl = true;
    });
    
    // Animate editing state
    _fadeController.reset();
    _fadeController.forward();
  }

  void _stopEditingUrl() {
    setState(() {
      _isEditingUrl = false;
    });
    
    // Animate back to normal state
    _fadeController.reset();
    _fadeController.forward();
  }

  void _submitUrl() {
    final newUrl = _urlController.text.trim();
    if (newUrl.isNotEmpty && newUrl != widget.url) {
      widget.onUrlChanged?.call(newUrl);
    }
    _stopEditingUrl();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppStateProvider>(
      builder: (context, appState, child) {
        return AnimatedBuilder(
          animation: _slideAnimation,
          builder: (context, child) {
            return SlideTransition(
              position: _slideAnimation,
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: AppBar(
                  title: _buildAnimatedTitle(),
                  actions: _buildAnimatedActions(appState),
                  leading: _buildAnimatedLeading(),
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  elevation: 0,
                  shadowColor: Colors.transparent,
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildAnimatedTitle() {
    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        return ScaleTransition(
          scale: _isEditingUrl ? _pulseAnimation : const AlwaysStoppedAnimation(1.0),
          child: _isEditingUrl ? _buildUrlEditor() : _buildUrlDisplay(),
        );
      },
    );
  }

  Widget _buildUrlDisplay() {
    return GestureDetector(
      onTap: _startEditingUrl,
      child: Container(
        height: 40,
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _isSecure ? Colors.green : Colors.grey[300]!,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            const SizedBox(width: 12),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Icon(
                _isSecure ? Icons.lock : Icons.lock_open,
                key: ValueKey(_isSecure),
                size: 16,
                color: _isSecure ? Colors.green : Colors.grey,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                widget.url,
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.black87,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 12),
          ],
        ),
      ),
    );
  }

  Widget _buildUrlEditor() {
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Theme.of(context).primaryColor,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).primaryColor.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),
          Icon(
            Icons.edit,
            size: 16,
            color: Theme.of(context).primaryColor,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _urlController,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.black87,
              ),
              decoration: const InputDecoration(
                border: InputBorder.none,
                hintText: 'Enter URL...',
                hintStyle: TextStyle(
                  fontSize: 14,
                  color: Colors.grey,
                ),
              ),
              onSubmitted: (_) => _submitUrl(),
              onEditingComplete: _submitUrl(),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.check, size: 20),
            onPressed: _submitUrl,
            color: Theme.of(context).primaryColor,
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 20),
            onPressed: _stopEditingUrl,
            color: Colors.grey,
          ),
        ],
      ),
    );
  }

  List<Widget> _buildAnimatedActions(AppStateProvider appState) {
    return [
      // Refresh button with loading animation
      AnimatedBuilder(
        animation: _pulseAnimation,
        builder: (context, child) {
          return ScaleTransition(
            scale: appState.isLoading ? _pulseAnimation : const AlwaysStoppedAnimation(1.0),
            child: IconButton(
              icon: Icon(
                appState.isLoading ? Icons.refresh : Icons.refresh,
                color: appState.isLoading ? Theme.of(context).primaryColor : Colors.grey[600],
              ),
              onPressed: () {
                // Trigger refresh
                widget.onUrlChanged?.call(widget.url);
              },
              tooltip: 'Refresh',
            ),
          );
        },
      ),
      
      // Open in browser button
      AnimatedBuilder(
        animation: _fadeAnimation,
        builder: (context, child) {
          return FadeTransition(
            opacity: _fadeAnimation,
            child: IconButton(
              icon: const Icon(Icons.open_in_browser),
              onPressed: _openInExternalBrowser,
              tooltip: 'Open in Browser',
            ),
          );
        },
      ),
      
      // Settings button
      AnimatedBuilder(
        animation: _fadeAnimation,
        builder: (context, child) {
          return FadeTransition(
            opacity: _fadeAnimation,
            child: IconButton(
              icon: const Icon(Icons.settings),
              onPressed: widget.onSettingsPressed,
              tooltip: 'Settings',
            ),
          );
        },
      ),
    ];
  }

  Widget _buildAnimatedLeading() {
    return AnimatedBuilder(
      animation: _fadeAnimation,
      builder: (context, child) {
        return FadeTransition(
          opacity: _fadeAnimation,
          child: IconButton(
            icon: const Icon(Icons.menu),
            onPressed: widget.onMenuPressed,
            tooltip: 'Menu',
          ),
        );
      },
    );
  }

  Future<void> _openInExternalBrowser() async {
    try {
      // This would typically use url_launcher
      // await launchUrl(Uri.parse(widget.url));
    } catch (e) {
      // Handle error
    }
  }
}
