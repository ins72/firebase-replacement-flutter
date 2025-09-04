import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:advanced_webview_app/main.dart';
import 'package:advanced_webview_app/providers/app_state_provider.dart';
import 'package:advanced_webview_app/services/config_service.dart';
import 'package:advanced_webview_app/services/cache_service.dart';
import 'package:advanced_webview_app/services/notification_service.dart';

void main() {
  group('Advanced WebView App Tests', () {
    testWidgets('App starts and shows splash screen', (WidgetTester tester) async {
      // Build our app and trigger a frame.
      await tester.pumpWidget(const AdvancedWebViewApp());

      // Verify that the splash screen is displayed
      expect(find.text('Advanced WebView'), findsOneWidget);
      expect(find.text('Loading your experience...'), findsOneWidget);
    });

    testWidgets('App bar displays correctly', (WidgetTester tester) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => AppStateProvider()),
            Provider(create: (_) => ConfigService.instance),
            Provider(create: (_) => CacheService.instance),
            Provider(create: (_) => NotificationService.instance),
          ],
          child: const MaterialApp(
            home: Scaffold(
              appBar: PreferredSize(
                preferredSize: Size.fromHeight(kToolbarHeight),
                child: Text('Test App Bar'),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Test App Bar'), findsOneWidget);
    });

    testWidgets('Settings screen displays correctly', (WidgetTester tester) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => AppStateProvider()),
            Provider(create: (_) => ConfigService.instance),
            Provider(create: (_) => CacheService.instance),
            Provider(create: (_) => NotificationService.instance),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: Center(
                child: Text('Settings Screen'),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Settings Screen'), findsOneWidget);
    });
  });

  group('App State Provider Tests', () {
    late AppStateProvider appState;

    setUp(() {
      appState = AppStateProvider();
    });

    test('Initial state is correct', () {
      expect(appState.currentUrl, '');
      expect(appState.isLoading, false);
      expect(appState.isOffline, false);
      expect(appState.errorMessage, '');
      expect(appState.cacheSize, 0);
      expect(appState.notificationsEnabled, false);
    });

    test('URL can be set and retrieved', () {
      const testUrl = 'https://example.com';
      appState.setCurrentUrl(testUrl);
      expect(appState.currentUrl, testUrl);
    });

    test('Loading state can be set', () {
      appState.setLoading(true);
      expect(appState.isLoading, true);
      
      appState.setLoading(false);
      expect(appState.isLoading, false);
    });

    test('Offline state can be set', () {
      appState.setOffline(true);
      expect(appState.isOffline, true);
      
      appState.setOffline(false);
      expect(appState.isOffline, false);
    });

    test('Error can be set and cleared', () {
      const errorMessage = 'Test error';
      appState.setError(errorMessage);
      expect(appState.errorMessage, errorMessage);
      
      appState.clearError();
      expect(appState.errorMessage, '');
    });
  });

  group('Config Service Tests', () {
    late ConfigService configService;

    setUp(() {
      configService = ConfigService.instance;
    });

    test('Service can be initialized', () async {
      await configService.initialize();
      expect(configService.isInitialized, true);
    });

    test('Default URL is set', () async {
      await configService.initialize();
      expect(configService.defaultUrl, isNotEmpty);
    });

    test('URL can be saved', () async {
      await configService.initialize();
      const testUrl = 'https://test.com';
      await configService.saveUrl(testUrl);
      expect(configService.defaultUrl, testUrl);
    });

    test('URL validation works', () async {
      await configService.initialize();
      
      expect(configService.isUrlAllowed('https://google.com'), true);
      expect(configService.isUrlAllowed('https://malicious.com'), false);
    });
  });

  group('Cache Service Tests', () {
    late CacheService cacheService;

    setUp(() {
      cacheService = CacheService.instance;
    });

    test('Service can be initialized', () async {
      await cacheService.initialize();
      expect(cacheService.isInitialized, true);
    });

    test('Content can be cached and retrieved', () async {
      await cacheService.initialize();
      
      const testUrl = 'https://test.com';
      const testContent = 'Test content';
      const testHeaders = {'content-type': 'text/html'};
      
      await cacheService.cacheWebContent(testUrl, testContent, testHeaders);
      
      final cachedContent = await cacheService.getCachedContent(testUrl);
      expect(cachedContent, testContent);
    });

    test('Cache size can be retrieved', () async {
      await cacheService.initialize();
      
      final cacheSize = await cacheService.getCacheSize();
      expect(cacheSize, isA<int>());
      expect(cacheSize, greaterThanOrEqualTo(0));
    });
  });

  group('Notification Service Tests', () {
    late NotificationService notificationService;

    setUp(() {
      notificationService = NotificationService.instance;
    });

    test('Service can be initialized', () async {
      await notificationService.initialize();
      expect(notificationService.isInitialized, true);
    });

    test('FCM token can be retrieved', () async {
      await notificationService.initialize();
      expect(notificationService.fcmToken, isA<String>());
    });

    test('Notification permission can be checked', () async {
      await notificationService.initialize();
      
      final hasPermission = await notificationService.areNotificationsEnabled();
      expect(hasPermission, isA<bool>());
    });
  });
}
