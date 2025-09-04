import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:device_info_plus/device_info_plus.dart';
import '../services/local_analytics_service.dart';

class PerformanceMonitor {
  static final PerformanceMonitor _instance = PerformanceMonitor._internal();
  static PerformanceMonitor get instance => _instance;
  PerformanceMonitor._internal();

  final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();

  bool _isInitialized = false;
  Map<String, dynamic> _deviceInfo = {};
  Map<String, int> _performanceMetrics = {};
  Timer? _metricsTimer;

  bool get isInitialized => _isInitialized;

  Future<void> initialize() async {
    try {
      await _initializeDeviceInfo();
      await _initializeAnalytics();
      _startMetricsCollection();
      _isInitialized = true;
    } catch (e) {
      print('Error initializing PerformanceMonitor: $e');
      _isInitialized = false;
    }
  }

  Future<void> _initializeDeviceInfo() async {
    if (Platform.isAndroid) {
      final androidInfo = await _deviceInfo.androidInfo;
      _deviceInfo = {
        'platform': 'Android',
        'version': androidInfo.version.release,
        'sdkInt': androidInfo.version.sdkInt,
        'model': androidInfo.model,
        'manufacturer': androidInfo.manufacturer,
        'isPhysicalDevice': androidInfo.isPhysicalDevice,
      };
    } else if (Platform.isIOS) {
      final iosInfo = await _deviceInfo.iosInfo;
      _deviceInfo = {
        'platform': 'iOS',
        'version': iosInfo.systemVersion,
        'model': iosInfo.model,
        'name': iosInfo.name,
        'isPhysicalDevice': iosInfo.isPhysicalDevice,
      };
    }
  }

  Future<void> _initializeAnalytics() async {
    // Local analytics is handled by LocalAnalyticsService
    // No external service initialization needed
  }

  void _startMetricsCollection() {
    _metricsTimer = Timer.periodic(const Duration(minutes: 1), (timer) {
      _collectPerformanceMetrics();
    });
  }

  void _collectPerformanceMetrics() {
    // Collect memory usage
    _performanceMetrics['memory_usage'] = _getMemoryUsage();
    
    // Collect other performance metrics
    _performanceMetrics['timestamp'] = DateTime.now().millisecondsSinceEpoch;
    
    // Send to analytics
    _sendMetricsToAnalytics();
  }

  int _getMemoryUsage() {
    // This is a simplified memory usage calculation
    // In a real implementation, you might use platform-specific methods
    return 0; // Placeholder
  }

  void _sendMetricsToAnalytics() {
    LocalAnalyticsService.instance.logEvent(
      'performance_metrics',
      parameters: _performanceMetrics,
    );
  }

  void trackPageLoad(String url, int loadTime) {
    LocalAnalyticsService.instance.logEvent(
      'page_load',
      parameters: {
        'url': url,
        'load_time': loadTime,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      },
    );
  }

  void trackError(String error, String? stackTrace) {
    LocalAnalyticsService.instance.logError(
      error,
      context: 'PerformanceMonitor',
      parameters: {
        'stackTrace': stackTrace,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      },
    );
  }

  void trackUserAction(String action, Map<String, dynamic>? parameters) {
    LocalAnalyticsService.instance.logUserAction(
      action,
      parameters: parameters,
    );
  }

  void trackCacheHit(String url) {
    LocalAnalyticsService.instance.logCacheHit(url);
  }

  void trackCacheMiss(String url) {
    LocalAnalyticsService.instance.logCacheMiss(url);
  }

  void trackNetworkRequest(String url, int responseTime, int statusCode) {
    LocalAnalyticsService.instance.logNetworkRequest(url, responseTime, statusCode);
  }

  void trackAppStart() {
    LocalAnalyticsService.instance.logAppStart();
  }

  void trackAppBackground() {
    LocalAnalyticsService.instance.logAppBackground();
  }

  void trackAppForeground() {
    LocalAnalyticsService.instance.logAppForeground();
  }

  Map<String, dynamic> getDeviceInfo() {
    return Map.from(_deviceInfo);
  }

  Map<String, int> getPerformanceMetrics() {
    return Map.from(_performanceMetrics);
  }

  void dispose() {
    _metricsTimer?.cancel();
  }
}
