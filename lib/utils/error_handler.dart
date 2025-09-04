import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'logger.dart';

class ErrorHandler {
  static final ErrorHandler _instance = ErrorHandler._internal();
  static ErrorHandler get instance => _instance;
  ErrorHandler._internal();

  static final FirebaseCrashlytics _crashlytics = FirebaseCrashlytics.instance;

  static void initialize() {
    // Handle Flutter framework errors
    FlutterError.onError = (FlutterErrorDetails details) {
      Logger.instance.fatal(
        'Flutter Error: ${details.exception}',
        error: details.exception,
        stackTrace: details.stack,
        data: {
          'library': details.library,
          'context': details.context?.toString(),
        },
      );
      
      _crashlytics.recordFlutterFatalError(details);
    };

    // Handle platform errors
    PlatformDispatcher.instance.onError = (error, stack) {
      Logger.instance.fatal(
        'Platform Error: $error',
        error: error,
        stackTrace: stack,
      );
      
      _crashlytics.recordError(error, stack, fatal: true);
      return true;
    };
  }

  static Future<void> handleAsyncError(
    Object error,
    StackTrace stackTrace, {
    String? context,
    Map<String, dynamic>? additionalData,
    bool fatal = false,
  }) async {
    Logger.instance.error(
      'Async Error${context != null ? ' in $context' : ''}: $error',
      error: error,
      stackTrace: stackTrace,
      data: additionalData,
    );

    if (fatal) {
      await _crashlytics.recordError(
        error,
        stackTrace,
        fatal: true,
        information: additionalData != null ? [additionalData] : null,
      );
    } else {
      await _crashlytics.recordError(
        error,
        stackTrace,
        fatal: false,
        information: additionalData != null ? [additionalData] : null,
      );
    }
  }

  static void handleWebViewError(String url, Object error, {StackTrace? stackTrace}) {
    Logger.instance.error(
      'WebView Error for URL: $url',
      tag: 'WebView',
      error: error,
      stackTrace: stackTrace,
      data: {'url': url},
    );
  }

  static void handleNetworkError(String url, Object error, {StackTrace? stackTrace}) {
    Logger.instance.error(
      'Network Error for URL: $url',
      tag: 'Network',
      error: error,
      stackTrace: stackTrace,
      data: {'url': url},
    );
  }

  static void handleCacheError(String operation, Object error, {StackTrace? stackTrace}) {
    Logger.instance.error(
      'Cache Error during $operation',
      tag: 'Cache',
      error: error,
      stackTrace: stackTrace,
      data: {'operation': operation},
    );
  }

  static void handleNotificationError(String operation, Object error, {StackTrace? stackTrace}) {
    Logger.instance.error(
      'Notification Error during $operation',
      tag: 'Notification',
      error: error,
      stackTrace: stackTrace,
      data: {'operation': operation},
    );
  }

  static void handleConfigError(String operation, Object error, {StackTrace? stackTrace}) {
    Logger.instance.error(
      'Config Error during $operation',
      tag: 'Config',
      error: error,
      stackTrace: stackTrace,
      data: {'operation': operation},
    );
  }

  static void showErrorSnackBar(BuildContext context, String message, {VoidCallback? onRetry}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 5),
        action: onRetry != null
            ? SnackBarAction(
                label: 'Retry',
                textColor: Colors.white,
                onPressed: onRetry,
              )
            : null,
      ),
    );
  }

  static void showWarningSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.warning, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.orange,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  static void showSuccessSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  static Future<void> showErrorDialog(
    BuildContext context,
    String title,
    String message, {
    String? retryText,
    VoidCallback? onRetry,
    String? cancelText,
    VoidCallback? onCancel,
  }) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.error, color: Colors.red),
              const SizedBox(width: 8),
              Text(title),
            ],
          ),
          content: Text(message),
          actions: [
            if (cancelText != null)
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  onCancel?.call();
                },
                child: Text(cancelText),
              ),
            if (retryText != null)
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  onRetry?.call();
                },
                child: Text(retryText),
              ),
          ],
        );
      },
    );
  }

  static Future<void> showWarningDialog(
    BuildContext context,
    String title,
    String message, {
    String? confirmText,
    VoidCallback? onConfirm,
    String? cancelText,
    VoidCallback? onCancel,
  }) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.warning, color: Colors.orange),
              const SizedBox(width: 8),
              Text(title),
            ],
          ),
          content: Text(message),
          actions: [
            if (cancelText != null)
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  onCancel?.call();
                },
                child: Text(cancelText),
              ),
            if (confirmText != null)
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  onConfirm?.call();
                },
                child: Text(confirmText),
              ),
          ],
        );
      },
    );
  }

  static void logUserInteraction(String action, {Map<String, dynamic>? data}) {
    Logger.instance.logUserAction(action, data: data);
  }

  static void logPerformanceIssue(String issue, {Map<String, dynamic>? data}) {
    Logger.instance.warning('Performance Issue: $issue', data: data);
  }

  static void logSecurityEvent(String event, {Map<String, dynamic>? data}) {
    Logger.instance.warning('Security Event: $event', data: data);
  }
}
