import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import '../utils/logger.dart';

class AccessibilityHelper {
  static final AccessibilityHelper _instance = AccessibilityHelper._internal();
  static AccessibilityHelper get instance => _instance;
  AccessibilityHelper._internal();

  bool _isAccessibilityEnabled = false;
  double _textScaleFactor = 1.0;
  bool _isHighContrast = false;
  bool _isScreenReaderEnabled = false;

  bool get isAccessibilityEnabled => _isAccessibilityEnabled;
  double get textScaleFactor => _textScaleFactor;
  bool get isHighContrast => _isHighContrast;
  bool get isScreenReaderEnabled => _isScreenReaderEnabled;

  void initialize(BuildContext context) {
    _textScaleFactor = MediaQuery.of(context).textScaleFactor;
    _isHighContrast = MediaQuery.of(context).highContrast;
    _isScreenReaderEnabled = MediaQuery.of(context).accessibleNavigation;
    _isAccessibilityEnabled = _isScreenReaderEnabled || _textScaleFactor > 1.0 || _isHighContrast;

    Logger.instance.info('Accessibility initialized', data: {
      'textScaleFactor': _textScaleFactor,
      'isHighContrast': _isHighContrast,
      'isScreenReaderEnabled': _isScreenReaderEnabled,
      'isAccessibilityEnabled': _isAccessibilityEnabled,
    });
  }

  void announceToScreenReader(String message) {
    if (_isScreenReaderEnabled) {
      SemanticsService.announce(message, TextDirection.ltr);
      Logger.instance.info('Screen reader announcement', data: {
        'message': message,
      });
    }
  }

  void announcePageChange(String pageName) {
    announceToScreenReader('Navigated to $pageName');
  }

  void announceError(String error) {
    announceToScreenReader('Error: $error');
  }

  void announceSuccess(String message) {
    announceToScreenReader('Success: $message');
  }

  void announceLoading(String message) {
    announceToScreenReader('Loading: $message');
  }

  void announceUrlChange(String url) {
    announceToScreenReader('Page loaded: $url');
  }

  void announceCacheUpdate(String message) {
    announceToScreenReader('Cache updated: $message');
  }

  void announceNotification(String message) {
    announceToScreenReader('Notification: $message');
  }

  Widget buildAccessibleButton({
    required String label,
    required VoidCallback onPressed,
    String? hint,
    String? semanticLabel,
    Widget? child,
  }) {
    return Semantics(
      label: semanticLabel ?? label,
      hint: hint,
      button: true,
      enabled: true,
      child: ElevatedButton(
        onPressed: onPressed,
        child: child ?? Text(label),
      ),
    );
  }

  Widget buildAccessibleIconButton({
    required String label,
    required VoidCallback onPressed,
    required IconData icon,
    String? hint,
  }) {
    return Semantics(
      label: label,
      hint: hint,
      button: true,
      enabled: true,
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon),
      ),
    );
  }

  Widget buildAccessibleTextField({
    required String label,
    required TextEditingController controller,
    String? hint,
    String? semanticLabel,
    TextInputType? keyboardType,
    bool obscureText = false,
  }) {
    return Semantics(
      label: semanticLabel ?? label,
      hint: hint,
      textField: true,
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: const OutlineInputBorder(),
        ),
        keyboardType: keyboardType,
        obscureText: obscureText,
      ),
    );
  }

  Widget buildAccessibleCard({
    required Widget child,
    String? label,
    String? hint,
    VoidCallback? onTap,
  }) {
    return Semantics(
      label: label,
      hint: hint,
      button: onTap != null,
      enabled: onTap != null,
      child: Card(
        child: InkWell(
          onTap: onTap,
          child: child,
        ),
      ),
    );
  }

  Widget buildAccessibleListTile({
    required String title,
    String? subtitle,
    Widget? leading,
    Widget? trailing,
    VoidCallback? onTap,
    String? hint,
  }) {
    return Semantics(
      label: title,
      hint: hint ?? subtitle,
      button: onTap != null,
      enabled: onTap != null,
      child: ListTile(
        title: Text(title),
        subtitle: subtitle != null ? Text(subtitle) : null,
        leading: leading,
        trailing: trailing,
        onTap: onTap,
      ),
    );
  }

  Widget buildAccessibleSwitch({
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
    String? hint,
  }) {
    return Semantics(
      label: label,
      hint: hint,
      toggled: value,
      child: SwitchListTile(
        title: Text(label),
        value: value,
        onChanged: onChanged,
      ),
    );
  }

  Widget buildAccessibleProgressIndicator({
    required String label,
    double? value,
    String? hint,
  }) {
    return Semantics(
      label: label,
      hint: hint,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (value != null)
            LinearProgressIndicator(value: value)
          else
            const LinearProgressIndicator(),
          const SizedBox(height: 8),
          Text(
            value != null ? '${(value * 100).toInt()}%' : 'Loading...',
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget buildAccessibleWebView({
    required String url,
    required Widget child,
  }) {
    return Semantics(
      label: 'Web content from $url',
      hint: 'Swipe to navigate, double tap to activate',
      child: child,
    );
  }

  Widget buildAccessibleErrorWidget({
    required String message,
    required VoidCallback onRetry,
    bool isOffline = false,
  }) {
    return Semantics(
      label: 'Error: $message',
      hint: 'Tap retry button to try again',
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isOffline ? Icons.wifi_off : Icons.error_outline,
            size: 80,
            color: isOffline ? Colors.orange : Colors.red[300],
          ),
          const SizedBox(height: 24),
          Text(
            isOffline ? 'No Internet Connection' : 'Something went wrong',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: const TextStyle(
              fontSize: 16,
              color: Colors.grey,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          buildAccessibleButton(
            label: 'Try Again',
            onPressed: onRetry,
            hint: 'Tap to retry loading the page',
          ),
        ],
      ),
    );
  }

  Widget buildAccessibleLoadingWidget({
    required String message,
    double? progress,
  }) {
    return Semantics(
      label: 'Loading: $message',
      hint: 'Please wait while content loads',
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(
            message,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
          if (progress != null) ...[
            const SizedBox(height: 16),
            buildAccessibleProgressIndicator(
              label: 'Loading progress',
              value: progress,
            ),
          ],
        ],
      ),
    );
  }

  Widget buildAccessibleAppBar({
    required String title,
    List<Widget>? actions,
    Widget? leading,
  }) {
    return Semantics(
      label: 'App bar with title: $title',
      child: AppBar(
        title: Text(title),
        actions: actions,
        leading: leading,
      ),
    );
  }

  Widget buildAccessibleBottomNavigation({
    required List<AccessibleBottomNavItem> items,
    required int currentIndex,
    required ValueChanged<int> onTap,
  }) {
    return Semantics(
      label: 'Bottom navigation with ${items.length} items',
      child: BottomNavigationBar(
        currentIndex: currentIndex,
        onTap: onTap,
        items: items.map((item) => BottomNavigationBarItem(
          icon: item.icon,
          label: item.label,
        )).toList(),
      ),
    );
  }

  Widget buildAccessibleDrawer({
    required List<AccessibleDrawerItem> items,
  }) {
    return Semantics(
      label: 'Navigation drawer with ${items.length} items',
      child: Drawer(
        child: ListView(
          children: items.map((item) => buildAccessibleListTile(
            title: item.title,
            subtitle: item.subtitle,
            leading: item.leading,
            trailing: item.trailing,
            onTap: item.onTap,
            hint: item.hint,
          )).toList(),
        ),
      ),
    );
  }

  Widget buildAccessibleSnackBar({
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
    SnackBarAction? action,
  }) {
    return Semantics(
      label: message,
      hint: actionLabel != null ? 'Tap $actionLabel to perform action' : null,
      child: SnackBar(
        content: Text(message),
        action: action ?? (actionLabel != null && onAction != null
            ? SnackBarAction(
                label: actionLabel,
                onPressed: onAction,
              )
            : null),
      ),
    );
  }

  Widget buildAccessibleDialog({
    required String title,
    required String content,
    List<Widget>? actions,
  }) {
    return Semantics(
      label: 'Dialog: $title',
      hint: 'Use actions to interact with dialog',
      child: AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: actions,
      ),
    );
  }

  Widget buildAccessibleModalBottomSheet({
    required String title,
    required Widget content,
    List<Widget>? actions,
  }) {
    return Semantics(
      label: 'Bottom sheet: $title',
      hint: 'Swipe down to close or use actions',
      child: Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            content,
            if (actions != null) ...[
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: actions,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class AccessibleBottomNavItem {
  final String label;
  final Widget icon;
  final String? hint;

  AccessibleBottomNavItem({
    required this.label,
    required this.icon,
    this.hint,
  });
}

class AccessibleDrawerItem {
  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final String? hint;

  AccessibleDrawerItem({
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.hint,
  });
}
