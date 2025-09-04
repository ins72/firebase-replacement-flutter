import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ConfigService {
  static final ConfigService _instance = ConfigService._internal();
  static ConfigService get instance => _instance;
  ConfigService._internal();

  Map<String, dynamic> _config = {};
  String? _defaultUrl;
  List<String> _allowedDomains = [];
  bool _isInitialized = false;

  Map<String, dynamic> get config => _config;
  String? get defaultUrl => _defaultUrl;
  List<String> get allowedDomains => _allowedDomains;
  bool get isInitialized => _isInitialized;

  Future<void> initialize() async {
    try {
      // Load default configuration
      await _loadDefaultConfig();
      
      // Load user preferences
      await _loadUserPreferences();
      
      _isInitialized = true;
    } catch (e) {
      print('Error initializing ConfigService: $e');
      _isInitialized = false;
    }
  }

  Future<void> _loadDefaultConfig() async {
    try {
      // Try to load from assets first
      final configString = await rootBundle.loadString('assets/config/app_config.json');
      _config = json.decode(configString);
    } catch (e) {
      // Fallback to default configuration
      _config = _getDefaultConfig();
    }
    
    _defaultUrl = _config['defaultUrl'] ?? 'https://www.google.com';
    _allowedDomains = List<String>.from(_config['allowedDomains'] ?? []);
  }

  Map<String, dynamic> _getDefaultConfig() {
    return {
      'defaultUrl': 'https://www.google.com',
      'allowedDomains': ['google.com', 'youtube.com', 'github.com'],
      'cacheEnabled': true,
      'cacheMaxAge': 7, // days
      'notificationsEnabled': true,
      'offlineMode': true,
      'performanceMonitoring': true,
      'userAgent': 'AdvancedWebViewApp/1.0.0',
      'javascriptEnabled': true,
      'domStorageEnabled': true,
      'databaseEnabled': true,
      'allowFileAccess': true,
      'allowContentAccess': true,
      'mediaPlaybackRequiresUserGesture': false,
      'webSecurity': true,
      'mixedContentMode': 0, // 0 = MIXED_CONTENT_NEVER_ALLOW
      'cacheMode': 0, // 0 = LOAD_DEFAULT
      'timeout': 30000, // milliseconds
      'retryAttempts': 3,
      'preloadResources': [
        'https://fonts.googleapis.com/css2?family=Roboto:wght@300;400;500;700&display=swap'
      ]
    };
  }

  Future<void> _loadUserPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    
    // Load saved URL
    final savedUrl = prefs.getString('saved_url');
    if (savedUrl != null && savedUrl.isNotEmpty) {
      _defaultUrl = savedUrl;
    }
    
    // Load other user preferences
    _config['cacheEnabled'] = prefs.getBool('cache_enabled') ?? _config['cacheEnabled'];
    _config['notificationsEnabled'] = prefs.getBool('notifications_enabled') ?? _config['notificationsEnabled'];
    _config['offlineMode'] = prefs.getBool('offline_mode') ?? _config['offlineMode'];
  }

  Future<void> saveUrl(String url) async {
    if (url.isNotEmpty) {
      _defaultUrl = url;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('saved_url', url);
    }
  }

  Future<void> updateConfig(Map<String, dynamic> newConfig) async {
    _config.addAll(newConfig);
    final prefs = await SharedPreferences.getInstance();
    
    for (final entry in newConfig.entries) {
      switch (entry.value.runtimeType) {
        case bool:
          await prefs.setBool(entry.key, entry.value as bool);
          break;
        case int:
          await prefs.setInt(entry.key, entry.value as int);
          break;
        case String:
          await prefs.setString(entry.key, entry.value as String);
          break;
        case double:
          await prefs.setDouble(entry.key, entry.value as double);
          break;
      }
    }
  }

  bool isUrlAllowed(String url) {
    if (_allowedDomains.isEmpty) return true;
    
    try {
      final uri = Uri.parse(url);
      return _allowedDomains.any((domain) => uri.host.endsWith(domain));
    } catch (e) {
      return false;
    }
  }

  String getUserAgent() {
    return _config['userAgent'] ?? 'AdvancedWebViewApp/1.0.0';
  }

  int getCacheMaxAge() {
    return _config['cacheMaxAge'] ?? 7;
  }

  int getTimeout() {
    return _config['timeout'] ?? 30000;
  }

  int getRetryAttempts() {
    return _config['retryAttempts'] ?? 3;
  }

  List<String> getPreloadResources() {
    return List<String>.from(_config['preloadResources'] ?? []);
  }

  bool isFeatureEnabled(String feature) {
    return _config[feature] ?? false;
  }
}
