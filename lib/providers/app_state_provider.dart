import 'package:flutter/material.dart';
import '../services/config_service.dart';
import '../services/cache_service.dart';
import '../services/notification_service.dart';

class AppStateProvider extends ChangeNotifier {
  String _currentUrl = '';
  bool _isLoading = false;
  bool _isOffline = false;
  String _errorMessage = '';
  Map<String, dynamic> _appSettings = {};
  int _cacheSize = 0;
  bool _notificationsEnabled = false;

  // Getters
  String get currentUrl => _currentUrl;
  bool get isLoading => _isLoading;
  bool get isOffline => _isOffline;
  String get errorMessage => _errorMessage;
  Map<String, dynamic> get appSettings => _appSettings;
  int get cacheSize => _cacheSize;
  bool get notificationsEnabled => _notificationsEnabled;

  AppStateProvider() {
    _initialize();
  }

  Future<void> initialize() async {
    await _initialize();
  }

  Future<void> _initialize() async {
    await _loadSettings();
    await _updateCacheSize();
    await _checkNotificationStatus();
  }

  Future<void> _loadSettings() async {
    _appSettings = ConfigService.instance.config;
    notifyListeners();
  }

  Future<void> _updateCacheSize() async {
    _cacheSize = await CacheService.instance.getCacheSize();
    notifyListeners();
  }

  Future<void> _checkNotificationStatus() async {
    _notificationsEnabled = await NotificationService.instance.areNotificationsEnabled();
    notifyListeners();
  }

  void setCurrentUrl(String url) {
    if (_currentUrl != url) {
      _currentUrl = url;
      notifyListeners();
    }
  }

  void setLoading(bool loading) {
    if (_isLoading != loading) {
      _isLoading = loading;
      notifyListeners();
    }
  }

  void setOffline(bool offline) {
    if (_isOffline != offline) {
      _isOffline = offline;
      notifyListeners();
    }
  }

  void setError(String? error) {
    _errorMessage = error ?? '';
    notifyListeners();
  }

  void clearError() {
    _errorMessage = '';
    notifyListeners();
  }

  Future<void> updateSetting(String key, dynamic value) async {
    _appSettings[key] = value;
    await ConfigService.instance.updateConfig({key: value});
    notifyListeners();
  }

  Future<void> saveUrl(String url) async {
    await ConfigService.instance.saveUrl(url);
    _currentUrl = url;
    notifyListeners();
  }

  Future<void> clearCache() async {
    await CacheService.instance.clearAllCache();
    await _updateCacheSize();
  }

  Future<void> refreshCacheSize() async {
    await _updateCacheSize();
  }

  Future<void> enableNotifications() async {
    await NotificationService.instance.requestNotificationPermission();
    await _checkNotificationStatus();
  }

  Future<void> sendTestNotification() async {
    await NotificationService.instance.sendTestNotification();
  }

  Map<String, dynamic> getCacheStats() {
    // This would typically return cache statistics
    return {
      'size': _cacheSize,
      'enabled': _appSettings['cacheEnabled'] ?? true,
      'maxAge': _appSettings['cacheMaxAge'] ?? 7,
    };
  }

  bool isFeatureEnabled(String feature) {
    return _appSettings[feature] ?? false;
  }

  void toggleFeature(String feature) {
    final currentValue = _appSettings[feature] ?? false;
    updateSetting(feature, !currentValue);
  }
}
