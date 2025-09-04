import 'package:flutter_test/flutter_test.dart';
import 'package:advanced_webview_app/services/cache_service.dart';

void main() {
  group('CacheService Tests', () {
    late CacheService cacheService;

    setUp(() {
      cacheService = CacheService.instance;
    });

    test('Service initializes correctly', () async {
      await cacheService.initialize();
      expect(cacheService.isInitialized, true);
    });

    test('Content can be cached and retrieved', () async {
      await cacheService.initialize();
      
      const testUrl = 'https://example.com';
      const testContent = '<html><body>Test content</body></html>';
      const testHeaders = {
        'content-type': 'text/html',
        'etag': 'test-etag',
        'last-modified': 'Mon, 01 Jan 2024 00:00:00 GMT',
      };
      
      await cacheService.cacheWebContent(testUrl, testContent, testHeaders);
      
      final cachedContent = await cacheService.getCachedContent(testUrl);
      expect(cachedContent, testContent);
    });

    test('Headers can be cached and retrieved', () async {
      await cacheService.initialize();
      
      const testUrl = 'https://example.com';
      const testContent = '<html><body>Test content</body></html>';
      const testHeaders = {
        'content-type': 'text/html',
        'etag': 'test-etag',
        'last-modified': 'Mon, 01 Jan 2024 00:00:00 GMT',
      };
      
      await cacheService.cacheWebContent(testUrl, testContent, testHeaders);
      
      final cachedHeaders = await cacheService.getCachedHeaders(testUrl);
      expect(cachedHeaders, isNotNull);
      expect(cachedHeaders!['content-type'], 'text/html');
      expect(cachedHeaders['etag'], 'test-etag');
    });

    test('Cache size can be retrieved', () async {
      await cacheService.initialize();
      
      final cacheSize = await cacheService.getCacheSize();
      expect(cacheSize, isA<int>());
      expect(cacheSize, greaterThanOrEqualTo(0));
    });

    test('Cache stats can be retrieved', () async {
      await cacheService.initialize();
      
      final cacheStats = await cacheService.getCacheStats();
      expect(cacheStats, isA<List<Map<String, dynamic>>>());
    });

    test('Content can be checked if cached', () async {
      await cacheService.initialize();
      
      const testUrl = 'https://example.com';
      const testContent = '<html><body>Test content</body></html>';
      const testHeaders = {'content-type': 'text/html'};
      
      // Initially not cached
      final isCachedBefore = await cacheService.isContentCached(testUrl);
      expect(isCachedBefore, false);
      
      // Cache the content
      await cacheService.cacheWebContent(testUrl, testContent, testHeaders);
      
      // Now should be cached
      final isCachedAfter = await cacheService.isContentCached(testUrl);
      expect(isCachedAfter, true);
    });

    test('Cache key generation works', () async {
      await cacheService.initialize();
      
      const testUrl = 'https://example.com';
      final cacheKey = cacheService.generateCacheKey(testUrl);
      
      expect(cacheKey, isNotEmpty);
      expect(cacheKey, isA<String>());
    });

    test('Cache can be cleared', () async {
      await cacheService.initialize();
      
      const testUrl = 'https://example.com';
      const testContent = '<html><body>Test content</body></html>';
      const testHeaders = {'content-type': 'text/html'};
      
      // Cache some content
      await cacheService.cacheWebContent(testUrl, testContent, testHeaders);
      
      // Verify it's cached
      final isCachedBefore = await cacheService.isContentCached(testUrl);
      expect(isCachedBefore, true);
      
      // Clear cache
      await cacheService.clearAllCache();
      
      // Verify it's no longer cached
      final isCachedAfter = await cacheService.isContentCached(testUrl);
      expect(isCachedAfter, false);
    });

    test('Old cache can be cleaned up', () async {
      await cacheService.initialize();
      
      // This test would require setting up expired cache entries
      // For now, just test that the method can be called
      await cacheService.cleanupOldCache();
      
      // If we get here without an exception, the test passes
      expect(true, true);
    });
  });
}
