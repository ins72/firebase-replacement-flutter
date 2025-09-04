import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/logger.dart';

class SelfHostedAPIService {
  static final SelfHostedAPIService _instance = SelfHostedAPIService._internal();
  static SelfHostedAPIService get instance => _instance;
  SelfHostedAPIService._internal();

  late Dio _dio;
  String? _baseUrl;
  String? _authToken;
  bool _isInitialized = false;

  bool get isInitialized => _isInitialized;
  String? get baseUrl => _baseUrl;
  String? get authToken => _authToken;

  Future<void> initialize({String? baseUrl}) async {
    try {
      _baseUrl = baseUrl ?? 'http://localhost:8095';
      
      _dio = Dio(BaseOptions(
        baseUrl: _baseUrl!,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ));

      // Add interceptors
      _dio.interceptors.add(LogInterceptor(
        requestBody: true,
        responseBody: true,
        logPrint: (object) => Logger.instance.debug('API: $object'),
      ));

      _dio.interceptors.add(InterceptorsWrapper(
        onRequest: (options, handler) {
          if (_authToken != null) {
            options.headers['Authorization'] = 'Bearer $_authToken';
          }
          handler.next(options);
        },
        onError: (error, handler) {
          Logger.instance.error('API Error', error: error);
          handler.next(error);
        },
      ));

      // Load saved auth token
      await _loadAuthToken();
      
      _isInitialized = true;
      Logger.instance.info('SelfHostedAPIService initialized', data: {'baseUrl': _baseUrl});
    } catch (e) {
      Logger.instance.error('Failed to initialize SelfHostedAPIService', error: e);
      _isInitialized = false;
    }
  }

  Future<void> _loadAuthToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _authToken = prefs.getString('auth_token');
    } catch (e) {
      Logger.instance.warning('Failed to load auth token', error: e);
    }
  }

  Future<void> _saveAuthToken(String token) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', token);
      _authToken = token;
    } catch (e) {
      Logger.instance.warning('Failed to save auth token', error: e);
    }
  }

  // ===========================================
  // ANALYTICS METHODS
  // ===========================================

  Future<void> trackEvent(String eventType, {Map<String, dynamic>? eventData, String? sessionId, Map<String, dynamic>? deviceInfo}) async {
    if (!_isInitialized) return;

    try {
      await _dio.post('/api/v1/analytics/events', data: {
        'eventType': eventType,
        'eventData': eventData ?? {},
        'sessionId': sessionId,
        'deviceInfo': deviceInfo ?? {},
      });
      
      Logger.instance.logAnalyticsEvent('Event tracked', data: {
        'eventType': eventType,
        'eventData': eventData,
      });
    } catch (e) {
      Logger.instance.error('Failed to track event', error: e);
    }
  }

  Future<void> trackPageView(String pageName, {String? url, int? loadTime}) async {
    await trackEvent('page_view', eventData: {
      'pageName': pageName,
      'url': url,
      'loadTime': loadTime,
    });
  }

  Future<void> trackUserAction(String action, {Map<String, dynamic>? parameters}) async {
    await trackEvent('user_action', eventData: {
      'action': action,
      'parameters': parameters ?? {},
    });
  }

  Future<void> trackPerformanceMetric(String metricName, double value, {String? unit, Map<String, dynamic>? metadata}) async {
    if (!_isInitialized) return;

    try {
      await _dio.post('/api/v1/analytics/metrics', data: {
        'metricName': metricName,
        'metricValue': value,
        'metricUnit': unit,
        'metadata': metadata ?? {},
      });
      
      Logger.instance.logPerformanceEvent('Metric tracked', data: {
        'metricName': metricName,
        'value': value,
        'unit': unit,
      });
    } catch (e) {
      Logger.instance.error('Failed to track performance metric', error: e);
    }
  }

  // ===========================================
  // NOTIFICATION METHODS
  // ===========================================

  Future<void> registerDevice(String deviceToken, {Map<String, dynamic>? deviceInfo}) async {
    if (!_isInitialized) return;

    try {
      await _dio.post('/api/v1/notifications/register-device', data: {
        'deviceToken': deviceToken,
        'deviceInfo': deviceInfo ?? {},
      });
      
      Logger.instance.logNotificationEvent('Device registered', data: {
        'deviceToken': deviceToken,
      });
    } catch (e) {
      Logger.instance.error('Failed to register device', error: e);
    }
  }

  Future<void> unregisterDevice(String deviceToken) async {
    if (!_isInitialized) return;

    try {
      await _dio.delete('/api/v1/notifications/unregister-device/$deviceToken');
      
      Logger.instance.logNotificationEvent('Device unregistered', data: {
        'deviceToken': deviceToken,
      });
    } catch (e) {
      Logger.instance.error('Failed to unregister device', error: e);
    }
  }

  Future<void> subscribeToTopic(String deviceToken, String topic) async {
    if (!_isInitialized) return;

    try {
      await _dio.post('/api/v1/notifications/subscribe-topic', data: {
        'deviceToken': deviceToken,
        'topic': topic,
      });
      
      Logger.instance.logNotificationEvent('Subscribed to topic', data: {
        'deviceToken': deviceToken,
        'topic': topic,
      });
    } catch (e) {
      Logger.instance.error('Failed to subscribe to topic', error: e);
    }
  }

  Future<void> unsubscribeFromTopic(String deviceToken, String topic) async {
    if (!_isInitialized) return;

    try {
      await _dio.post('/api/v1/notifications/unsubscribe-topic', data: {
        'deviceToken': deviceToken,
        'topic': topic,
      });
      
      Logger.instance.logNotificationEvent('Unsubscribed from topic', data: {
        'deviceToken': deviceToken,
        'topic': topic,
      });
    } catch (e) {
      Logger.instance.error('Failed to unsubscribe from topic', error: e);
    }
  }

  // ===========================================
  // CRASH REPORTING METHODS
  // ===========================================

  Future<void> reportCrash(String error, {String? stackTrace, Map<String, dynamic>? deviceInfo, String? appVersion}) async {
    if (!_isInitialized) return;

    try {
      await _dio.post('/api/v1/crash/report', data: {
        'errorMessage': error,
        'stackTrace': stackTrace,
        'deviceInfo': deviceInfo ?? {},
        'appVersion': appVersion,
        'severity': 'error',
      });
      
      Logger.instance.error('Crash reported', data: {
        'error': error,
        'stackTrace': stackTrace,
      });
    } catch (e) {
      Logger.instance.error('Failed to report crash', error: e);
    }
  }

  // ===========================================
  // CONFIGURATION METHODS
  // ===========================================

  Future<Map<String, dynamic>?> getRemoteConfig() async {
    if (!_isInitialized) return null;

    try {
      final response = await _dio.get('/api/v1/config/remote');
      return response.data['config'];
    } catch (e) {
      Logger.instance.error('Failed to get remote config', error: e);
      return null;
    }
  }

  Future<void> updateRemoteConfig(String key, dynamic value) async {
    if (!_isInitialized) return;

    try {
      await _dio.put('/api/v1/config/remote/$key', data: {
        'value': value,
      });
      
      Logger.instance.info('Remote config updated', data: {
        'key': key,
        'value': value,
      });
    } catch (e) {
      Logger.instance.error('Failed to update remote config', error: e);
    }
  }

  // ===========================================
  // AUTHENTICATION METHODS
  // ===========================================

  Future<bool> authenticate(String email, String password) async {
    if (!_isInitialized) return false;

    try {
      final response = await _dio.post('/api/v1/auth/login', data: {
        'email': email,
        'password': password,
      });

      if (response.statusCode == 200) {
        final token = response.data['token'];
        await _saveAuthToken(token);
        return true;
      }
      return false;
    } catch (e) {
      Logger.instance.error('Authentication failed', error: e);
      return false;
    }
  }

  Future<void> logout() async {
    try {
      if (_authToken != null) {
        await _dio.post('/api/v1/auth/logout');
      }
      await _saveAuthToken('');
      _authToken = null;
    } catch (e) {
      Logger.instance.error('Logout failed', error: e);
    }
  }

  // ===========================================
  // FILE STORAGE METHODS
  // ===========================================

  Future<String?> uploadFile(String filePath, String fileName, {String? bucket}) async {
    if (!_isInitialized) return null;

    try {
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(filePath, filename: fileName),
        'bucket': bucket ?? 'default',
      });

      final response = await _dio.post('/api/v1/storage/upload', data: formData);
      return response.data['fileUrl'];
    } catch (e) {
      Logger.instance.error('Failed to upload file', error: e);
      return null;
    }
  }

  Future<bool> deleteFile(String fileId) async {
    if (!_isInitialized) return false;

    try {
      await _dio.delete('/api/v1/storage/files/$fileId');
      return true;
    } catch (e) {
      Logger.instance.error('Failed to delete file', error: e);
      return false;
    }
  }

  // ===========================================
  // HEALTH CHECK
  // ===========================================

  Future<bool> checkHealth() async {
    if (!_isInitialized) return false;

    try {
      final response = await _dio.get('/health');
      return response.statusCode == 200;
    } catch (e) {
      Logger.instance.error('Health check failed', error: e);
      return false;
    }
  }

  // ===========================================
  // UTILITY METHODS
  // ===========================================

  void setBaseUrl(String baseUrl) {
    _baseUrl = baseUrl;
    if (_isInitialized) {
      _dio.options.baseUrl = baseUrl;
    }
  }

  void setAuthToken(String token) {
    _authToken = token;
  }

  Map<String, dynamic> getConnectionInfo() {
    return {
      'baseUrl': _baseUrl,
      'isInitialized': _isInitialized,
      'hasAuthToken': _authToken != null,
    };
  }
}
