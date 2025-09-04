import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/logger.dart';

class LocalNotificationService {
  static final LocalNotificationService _instance = LocalNotificationService._internal();
  static LocalNotificationService get instance => _instance;
  LocalNotificationService._internal();

  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  
  bool _isInitialized = false;
  int _notificationId = 0;

  bool get isInitialized => _isInitialized;

  Future<void> initialize() async {
    try {
      await _initializeLocalNotifications();
      await _requestPermissions();
      _isInitialized = true;
      
      Logger.instance.info('LocalNotificationService initialized');
    } catch (e) {
      Logger.instance.error('Error initializing LocalNotificationService', error: e);
      _isInitialized = false;
    }
  }

  Future<void> _initializeLocalNotifications() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    await _localNotifications.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );
  }

  Future<void> _requestPermissions() async {
    // Request notification permission
    await Permission.notification.request();
  }

  void _onNotificationTapped(NotificationResponse response) {
    Logger.instance.info('Local notification tapped', data: {
      'payload': response.payload,
      'actionId': response.actionId,
    });
    
    if (response.payload != null) {
      try {
        final data = json.decode(response.payload!);
        _handleNotificationAction(Map<String, dynamic>.from(data));
      } catch (e) {
        Logger.instance.warning('Failed to parse notification payload', error: e);
      }
    }
  }

  void _handleNotificationAction(Map<String, dynamic> data) {
    final String? action = data['action'];
    final String? url = data['url'];
    
    Logger.instance.info('Handling notification action', data: data);
    
    switch (action) {
      case 'navigate':
        if (url != null) {
          // Handle navigation - this would typically trigger a callback
          Logger.instance.info('Navigate to URL: $url');
        }
        break;
      case 'refresh':
        // Handle refresh action
        Logger.instance.info('Refresh requested');
        break;
      case 'settings':
        // Handle settings action
        Logger.instance.info('Settings requested');
        break;
    }
  }

  Future<void> showNotification({
    required String title,
    required String body,
    String? payload,
    int? id,
    NotificationDetails? notificationDetails,
  }) async {
    if (!_isInitialized) {
      Logger.instance.warning('LocalNotificationService not initialized');
      return;
    }

    try {
      final notificationId = id ?? ++_notificationId;
      
      await _localNotifications.show(
        notificationId,
        title,
        body,
        notificationDetails ?? _getDefaultNotificationDetails(),
        payload: payload,
      );
      
      Logger.instance.info('Notification shown', data: {
        'id': notificationId,
        'title': title,
        'body': body,
      });
    } catch (e) {
      Logger.instance.error('Failed to show notification', error: e);
    }
  }

  NotificationDetails _getDefaultNotificationDetails() {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'webview_notifications',
      'WebView Notifications',
      channelDescription: 'Notifications for the WebView app',
      importance: Importance.max,
      priority: Priority.high,
      showWhen: true,
    );

    const DarwinNotificationDetails iOSPlatformChannelSpecifics =
        DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    return const NotificationDetails(
      android: androidPlatformChannelSpecifics,
      iOS: iOSPlatformChannelSpecifics,
    );
  }

  Future<void> scheduleNotification({
    required String title,
    required String body,
    required DateTime scheduledDate,
    String? payload,
    int? id,
  }) async {
    if (!_isInitialized) {
      Logger.instance.warning('LocalNotificationService not initialized');
      return;
    }

    try {
      final notificationId = id ?? ++_notificationId;
      
      await _localNotifications.zonedSchedule(
        notificationId,
        title,
        body,
        scheduledDate,
        _getDefaultNotificationDetails(),
        payload: payload,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );
      
      Logger.instance.info('Notification scheduled', data: {
        'id': notificationId,
        'title': title,
        'scheduledDate': scheduledDate.toIso8601String(),
      });
    } catch (e) {
      Logger.instance.error('Failed to schedule notification', error: e);
    }
  }

  Future<void> showPageLoadNotification(String url, int loadTime) async {
    await showNotification(
      title: 'Page Loaded',
      body: 'Loaded in ${loadTime}ms',
      payload: json.encode({
        'action': 'navigate',
        'url': url,
        'timestamp': DateTime.now().toIso8601String(),
      }),
    );
  }

  Future<void> showCacheUpdateNotification(String message) async {
    await showNotification(
      title: 'Cache Updated',
      body: message,
      payload: json.encode({
        'action': 'refresh',
        'timestamp': DateTime.now().toIso8601String(),
      }),
    );
  }

  Future<void> showErrorNotification(String error) async {
    await showNotification(
      title: 'Error Occurred',
      body: error,
      payload: json.encode({
        'action': 'settings',
        'error': error,
        'timestamp': DateTime.now().toIso8601String(),
      }),
    );
  }

  Future<void> showOfflineNotification() async {
    await showNotification(
      title: 'You are offline',
      body: 'Some features may not be available',
      payload: json.encode({
        'action': 'refresh',
        'type': 'offline',
        'timestamp': DateTime.now().toIso8601String(),
      }),
    );
  }

  Future<void> showOnlineNotification() async {
    await showNotification(
      title: 'You are back online',
      body: 'All features are now available',
      payload: json.encode({
        'action': 'refresh',
        'type': 'online',
        'timestamp': DateTime.now().toIso8601String(),
      }),
    );
  }

  Future<void> cancelNotification(int id) async {
    try {
      await _localNotifications.cancel(id);
      Logger.instance.info('Notification cancelled', data: {'id': id});
    } catch (e) {
      Logger.instance.error('Failed to cancel notification', error: e);
    }
  }

  Future<void> cancelAllNotifications() async {
    try {
      await _localNotifications.cancelAll();
      Logger.instance.info('All notifications cancelled');
    } catch (e) {
      Logger.instance.error('Failed to cancel all notifications', error: e);
    }
  }

  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    try {
      return await _localNotifications.pendingNotificationRequests();
    } catch (e) {
      Logger.instance.error('Failed to get pending notifications', error: e);
      return [];
    }
  }

  Future<bool> areNotificationsEnabled() async {
    try {
      final status = await Permission.notification.status;
      return status == PermissionStatus.granted;
    } catch (e) {
      Logger.instance.error('Failed to check notification permission', error: e);
      return false;
    }
  }

  Future<void> requestNotificationPermission() async {
    try {
      await Permission.notification.request();
      Logger.instance.info('Notification permission requested');
    } catch (e) {
      Logger.instance.error('Failed to request notification permission', error: e);
    }
  }

  Future<void> createNotificationChannels() async {
    if (!_isInitialized) return;

    try {
      // Create different notification channels for different types
      const List<AndroidNotificationChannel> channels = [
        AndroidNotificationChannel(
          'webview_notifications',
          'WebView Notifications',
          description: 'General notifications for the WebView app',
          importance: Importance.max,
        ),
        AndroidNotificationChannel(
          'page_events',
          'Page Events',
          description: 'Notifications for page loading and navigation events',
          importance: Importance.high,
        ),
        AndroidNotificationChannel(
          'cache_events',
          'Cache Events',
          description: 'Notifications for cache updates and management',
          importance: Importance.medium,
        ),
        AndroidNotificationChannel(
          'error_events',
          'Error Events',
          description: 'Notifications for errors and warnings',
          importance: Importance.high,
        ),
      ];

      for (final channel in channels) {
        await _localNotifications
            .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
            ?.createNotificationChannel(channel);
      }
      
      Logger.instance.info('Notification channels created');
    } catch (e) {
      Logger.instance.error('Failed to create notification channels', error: e);
    }
  }
}
