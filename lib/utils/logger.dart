import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';

enum LogLevel {
  debug,
  info,
  warning,
  error,
  fatal,
}

class Logger {
  static final Logger _instance = Logger._internal();
  static Logger get instance => _instance;
  Logger._internal();

  static const String _tag = 'AdvancedWebViewApp';
  static final FirebaseCrashlytics _crashlytics = FirebaseCrashlytics.instance;

  void debug(String message, {String? tag, Map<String, dynamic>? data}) {
    _log(LogLevel.debug, message, tag: tag, data: data);
  }

  void info(String message, {String? tag, Map<String, dynamic>? data}) {
    _log(LogLevel.info, message, tag: tag, data: data);
  }

  void warning(String message, {String? tag, Map<String, dynamic>? data}) {
    _log(LogLevel.warning, message, tag: tag, data: data);
  }

  void error(String message, {String? tag, Map<String, dynamic>? data, Object? error, StackTrace? stackTrace}) {
    _log(LogLevel.error, message, tag: tag, data: data, error: error, stackTrace: stackTrace);
  }

  void fatal(String message, {String? tag, Map<String, dynamic>? data, Object? error, StackTrace? stackTrace}) {
    _log(LogLevel.fatal, message, tag: tag, data: data, error: error, stackTrace: stackTrace);
  }

  void _log(
    LogLevel level,
    String message, {
    String? tag,
    Map<String, dynamic>? data,
    Object? error,
    StackTrace? stackTrace,
  }) {
    final logTag = tag ?? _tag;
    final timestamp = DateTime.now().toIso8601String();
    final levelStr = level.name.toUpperCase();
    
    // Format the log message
    final formattedMessage = '[$timestamp] [$levelStr] [$logTag] $message';
    
    // Add data if provided
    final fullMessage = data != null ? '$formattedMessage | Data: $data' : formattedMessage;
    
    // Log to console in debug mode
    if (kDebugMode) {
      switch (level) {
        case LogLevel.debug:
          developer.log(fullMessage, name: logTag, level: 500);
          break;
        case LogLevel.info:
          developer.log(fullMessage, name: logTag, level: 800);
          break;
        case LogLevel.warning:
          developer.log(fullMessage, name: logTag, level: 900);
          break;
        case LogLevel.error:
          developer.log(fullMessage, name: logTag, level: 1000, error: error);
          break;
        case LogLevel.fatal:
          developer.log(fullMessage, name: logTag, level: 1200, error: error);
          break;
      }
    }
    
    // Send to Crashlytics for error and fatal levels
    if (level == LogLevel.error || level == LogLevel.fatal) {
      if (error != null) {
        _crashlytics.recordError(
          error,
          stackTrace,
          fatal: level == LogLevel.fatal,
          information: data != null ? [data] : null,
        );
      } else {
        _crashlytics.log('$fullMessage ${error != null ? '| Error: $error' : ''}');
      }
    }
  }

  void logWebViewEvent(String event, {Map<String, dynamic>? data}) {
    info('WebView Event: $event', tag: 'WebView', data: data);
  }

  void logCacheEvent(String event, {Map<String, dynamic>? data}) {
    info('Cache Event: $event', tag: 'Cache', data: data);
  }

  void logNetworkEvent(String event, {Map<String, dynamic>? data}) {
    info('Network Event: $event', tag: 'Network', data: data);
  }

  void logNotificationEvent(String event, {Map<String, dynamic>? data}) {
    info('Notification Event: $event', tag: 'Notification', data: data);
  }

  void logPerformanceEvent(String event, {Map<String, dynamic>? data}) {
    info('Performance Event: $event', tag: 'Performance', data: data);
  }

  void logUserAction(String action, {Map<String, dynamic>? data}) {
    info('User Action: $action', tag: 'UserAction', data: data);
  }

  void logError(String context, Object error, [StackTrace? stackTrace]) {
    this.error('Error in $context', error: error, stackTrace: stackTrace);
  }

  void logWarning(String context, String message, {Map<String, dynamic>? data}) {
    warning('Warning in $context: $message', data: data);
  }
}
