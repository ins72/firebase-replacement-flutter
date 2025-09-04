import 'package:flutter_test/flutter_test.dart';
import 'package:advanced_webview_app/services/config_service.dart';

void main() {
  group('ConfigService Tests', () {
    late ConfigService configService;

    setUp(() {
      configService = ConfigService.instance;
    });

    test('Service initializes correctly', () async {
      await configService.initialize();
      expect(configService.isInitialized, true);
    });

    test('Default configuration is loaded', () async {
      await configService.initialize();
      
      expect(configService.defaultUrl, isNotEmpty);
      expect(configService.allowedDomains, isNotEmpty);
      expect(configService.config, isNotEmpty);
    });

    test('URL can be saved and retrieved', () async {
      await configService.initialize();
      
      const testUrl = 'https://example.com';
      await configService.saveUrl(testUrl);
      
      expect(configService.defaultUrl, testUrl);
    });

    test('URL validation works correctly', () async {
      await configService.initialize();
      
      // Test allowed domains
      expect(configService.isUrlAllowed('https://google.com'), true);
      expect(configService.isUrlAllowed('https://youtube.com'), true);
      
      // Test disallowed domains
      expect(configService.isUrlAllowed('https://malicious.com'), false);
      expect(configService.isUrlAllowed('https://phishing.com'), false);
    });

    test('Configuration can be updated', () async {
      await configService.initialize();
      
      final newConfig = {
        'cacheEnabled': false,
        'notificationsEnabled': false,
        'offlineMode': false,
      };
      
      await configService.updateConfig(newConfig);
      
      expect(configService.config['cacheEnabled'], false);
      expect(configService.config['notificationsEnabled'], false);
      expect(configService.config['offlineMode'], false);
    });

    test('User agent is returned correctly', () async {
      await configService.initialize();
      
      final userAgent = configService.getUserAgent();
      expect(userAgent, isNotEmpty);
      expect(userAgent, contains('AdvancedWebViewApp'));
    });

    test('Cache settings are returned correctly', () async {
      await configService.initialize();
      
      final cacheMaxAge = configService.getCacheMaxAge();
      expect(cacheMaxAge, isA<int>());
      expect(cacheMaxAge, greaterThan(0));
    });

    test('Timeout settings are returned correctly', () async {
      await configService.initialize();
      
      final timeout = configService.getTimeout();
      expect(timeout, isA<int>());
      expect(timeout, greaterThan(0));
    });

    test('Retry attempts are returned correctly', () async {
      await configService.initialize();
      
      final retryAttempts = configService.getRetryAttempts();
      expect(retryAttempts, isA<int>());
      expect(retryAttempts, greaterThan(0));
    });

    test('Preload resources are returned correctly', () async {
      await configService.initialize();
      
      final preloadResources = configService.getPreloadResources();
      expect(preloadResources, isA<List<String>>());
    });

    test('Feature enabled check works correctly', () async {
      await configService.initialize();
      
      expect(configService.isFeatureEnabled('cacheEnabled'), isA<bool>());
      expect(configService.isFeatureEnabled('notificationsEnabled'), isA<bool>());
      expect(configService.isFeatureEnabled('offlineMode'), isA<bool>());
    });
  });
}
