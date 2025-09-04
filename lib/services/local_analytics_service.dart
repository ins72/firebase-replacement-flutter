import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:device_info_plus/device_info_plus.dart';
import '../utils/logger.dart';

class LocalAnalyticsService {
  static final LocalAnalyticsService _instance = LocalAnalyticsService._internal();
  static LocalAnalyticsService get instance => _instance;
  LocalAnalyticsService._internal();

  bool _isInitialized = false;
  Map<String, dynamic> _deviceInfo = {};
  List<Map<String, dynamic>> _events = [];
  Map<String, int> _counters = {};
  Map<String, double> _metrics = {};

  bool get isInitialized => _isInitialized;
  List<Map<String, dynamic>> get events => List.from(_events);
  Map<String, int> get counters => Map.from(_counters);
  Map<String, double> get metrics => Map.from(_metrics);

  Future<void> initialize() async {
    try {
      await _initializeDeviceInfo();
      await _loadStoredData();
      _isInitialized = true;
      
      Logger.instance.info('LocalAnalyticsService initialized');
    } catch (e) {
      Logger.instance.error('Error initializing LocalAnalyticsService', error: e);
      _isInitialized = false;
    }
  }

  Future<void> _initializeDeviceInfo() async {
    try {
      final deviceInfo = DeviceInfoPlugin();
      
      if (Platform.isAndroid) {
        final androidInfo = await deviceInfo.androidInfo;
        _deviceInfo = {
          'platform': 'Android',
          'version': androidInfo.version.release,
          'sdkInt': androidInfo.version.sdkInt,
          'model': androidInfo.model,
          'manufacturer': androidInfo.manufacturer,
          'isPhysicalDevice': androidInfo.isPhysicalDevice,
          'brand': androidInfo.brand,
          'device': androidInfo.device,
          'product': androidInfo.product,
          'hardware': androidInfo.hardware,
        };
      } else if (Platform.isIOS) {
        final iosInfo = await deviceInfo.iosInfo;
        _deviceInfo = {
          'platform': 'iOS',
          'version': iosInfo.systemVersion,
          'model': iosInfo.model,
          'name': iosInfo.name,
          'isPhysicalDevice': iosInfo.isPhysicalDevice,
          'systemName': iosInfo.systemName,
          'localizedModel': iosInfo.localizedModel,
          'identifierForVendor': iosInfo.identifierForVendor,
        };
      }
    } catch (e) {
      Logger.instance.error('Failed to initialize device info', error: e);
    }
  }

  Future<void> _loadStoredData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Load events
      final eventsJson = prefs.getString('analytics_events');
      if (eventsJson != null) {
        final List<dynamic> eventsList = json.decode(eventsJson);
        _events = eventsList.cast<Map<String, dynamic>>();
      }
      
      // Load counters
      final countersJson = prefs.getString('analytics_counters');
      if (countersJson != null) {
        final Map<String, dynamic> countersMap = json.decode(countersJson);
        _counters = countersMap.map((key, value) => MapEntry(key, value as int));
      }
      
      // Load metrics
      final metricsJson = prefs.getString('analytics_metrics');
      if (metricsJson != null) {
        final Map<String, dynamic> metricsMap = json.decode(metricsJson);
        _metrics = metricsMap.map((key, value) => MapEntry(key, value as double));
      }
    } catch (e) {
      Logger.instance.error('Failed to load stored analytics data', error: e);
    }
  }

  Future<void> _saveData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Save events (keep only last 1000)
      final eventsToSave = _events.length > 1000 
          ? _events.sublist(_events.length - 1000)
          : _events;
      await prefs.setString('analytics_events', json.encode(eventsToSave));
      
      // Save counters
      await prefs.setString('analytics_counters', json.encode(_counters));
      
      // Save metrics
      await prefs.setString('analytics_metrics', json.encode(_metrics));
    } catch (e) {
      Logger.instance.error('Failed to save analytics data', error: e);
    }
  }

  void logEvent(String eventName, {Map<String, dynamic>? parameters}) {
    if (!_isInitialized) return;

    try {
      final event = {
        'eventName': eventName,
        'timestamp': DateTime.now().toIso8601String(),
        'parameters': parameters ?? {},
        'deviceInfo': _deviceInfo,
      };
      
      _events.add(event);
      
      // Increment counter
      _counters[eventName] = (_counters[eventName] ?? 0) + 1;
      
      Logger.instance.logPerformanceEvent('Event logged', data: {
        'eventName': eventName,
        'parameters': parameters,
      });
      
      // Save data periodically
      if (_events.length % 10 == 0) {
        _saveData();
      }
    } catch (e) {
      Logger.instance.error('Failed to log event', error: e);
    }
  }

  void logPageView(String pageName, {String? url, int? loadTime}) {
    logEvent('page_view', parameters: {
      'pageName': pageName,
      'url': url,
      'loadTime': loadTime,
    });
  }

  void logUserAction(String action, {Map<String, dynamic>? parameters}) {
    logEvent('user_action', parameters: {
      'action': action,
      ...?parameters,
    });
  }

  void logError(String error, {String? context, Map<String, dynamic>? parameters}) {
    logEvent('error', parameters: {
      'error': error,
      'context': context,
      ...?parameters,
    });
  }

  void logPerformance(String metric, double value, {String? unit}) {
    if (!_isInitialized) return;

    try {
      final key = unit != null ? '${metric}_$unit' : metric;
      _metrics[key] = value;
      
      logEvent('performance_metric', parameters: {
        'metric': metric,
        'value': value,
        'unit': unit,
      });
    } catch (e) {
      Logger.instance.error('Failed to log performance metric', error: e);
    }
  }

  void logCacheHit(String url) {
    logEvent('cache_hit', parameters: {'url': url});
  }

  void logCacheMiss(String url) {
    logEvent('cache_miss', parameters: {'url': url});
  }

  void logNetworkRequest(String url, int responseTime, int statusCode) {
    logEvent('network_request', parameters: {
      'url': url,
      'responseTime': responseTime,
      'statusCode': statusCode,
    });
  }

  void logAppStart() {
    logEvent('app_start', parameters: {
      'deviceInfo': _deviceInfo,
    });
  }

  void logAppBackground() {
    logEvent('app_background');
  }

  void logAppForeground() {
    logEvent('app_foreground');
  }

  void incrementCounter(String counterName, {int increment = 1}) {
    if (!_isInitialized) return;
    
    _counters[counterName] = (_counters[counterName] ?? 0) + increment;
    _saveData();
  }

  void setMetric(String metricName, double value) {
    if (!_isInitialized) return;
    
    _metrics[metricName] = value;
    _saveData();
  }

  double getMetric(String metricName) {
    return _metrics[metricName] ?? 0.0;
  }

  int getCounter(String counterName) {
    return _counters[counterName] ?? 0;
  }

  List<Map<String, dynamic>> getEventsByType(String eventType) {
    return _events.where((event) => event['eventName'] == eventType).toList();
  }

  Map<String, dynamic> getAnalyticsSummary() {
    final now = DateTime.now();
    final last24Hours = now.subtract(const Duration(hours: 24));
    
    final recentEvents = _events.where((event) {
      final timestamp = DateTime.parse(event['timestamp']);
      return timestamp.isAfter(last24Hours);
    }).toList();
    
    return {
      'totalEvents': _events.length,
      'recentEvents': recentEvents.length,
      'totalCounters': _counters.length,
      'totalMetrics': _metrics.length,
      'deviceInfo': _deviceInfo,
      'topEvents': _getTopEvents(),
      'recentActivity': recentEvents.take(10).toList(),
    };
  }

  List<Map<String, dynamic>> _getTopEvents() {
    final eventCounts = <String, int>{};
    
    for (final event in _events) {
      final eventName = event['eventName'] as String;
      eventCounts[eventName] = (eventCounts[eventName] ?? 0) + 1;
    }
    
    final sortedEvents = eventCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    return sortedEvents.take(10).map((entry) => {
      'eventName': entry.key,
      'count': entry.value,
    }).toList();
  }

  Future<void> exportData() async {
    try {
      final data = {
        'events': _events,
        'counters': _counters,
        'metrics': _metrics,
        'deviceInfo': _deviceInfo,
        'exportTimestamp': DateTime.now().toIso8601String(),
      };
      
      final jsonString = json.encode(data);
      
      // Save to file (this would typically be saved to a file)
      Logger.instance.info('Analytics data exported', data: {
        'eventCount': _events.length,
        'counterCount': _counters.length,
        'metricCount': _metrics.length,
      });
      
      return Future.value(jsonString);
    } catch (e) {
      Logger.instance.error('Failed to export analytics data', error: e);
      rethrow;
    }
  }

  Future<void> clearData() async {
    try {
      _events.clear();
      _counters.clear();
      _metrics.clear();
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('analytics_events');
      await prefs.remove('analytics_counters');
      await prefs.remove('analytics_metrics');
      
      Logger.instance.info('Analytics data cleared');
    } catch (e) {
      Logger.instance.error('Failed to clear analytics data', error: e);
    }
  }

  Future<void> dispose() async {
    await _saveData();
  }
}
