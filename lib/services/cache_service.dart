import 'dart:io';
import 'dart:convert';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:crypto/crypto.dart';

class CacheService {
  static final CacheService _instance = CacheService._internal();
  static CacheService get instance => _instance;
  CacheService._internal();

  static const String _cacheTable = 'webview_cache';
  static const String _cacheVersion = '1.0';
  
  Database? _database;
  CustomCacheManager? _cacheManager;
  bool _isInitialized = false;

  bool get isInitialized => _isInitialized;

  Future<void> initialize() async {
    try {
      await _initDatabase();
      await _initCacheManager();
      _isInitialized = true;
    } catch (e) {
      print('Error initializing CacheService: $e');
      _isInitialized = false;
    }
  }

  Future<void> _initDatabase() async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final path = join(documentsDirectory.path, 'webview_cache.db');
    
    _database = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) {
        return db.execute('''
          CREATE TABLE $_cacheTable (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            url TEXT UNIQUE NOT NULL,
            content TEXT NOT NULL,
            headers TEXT,
            timestamp INTEGER NOT NULL,
            expires_at INTEGER,
            size INTEGER DEFAULT 0,
            content_type TEXT,
            etag TEXT,
            last_modified TEXT
          )
        ''');
      },
    );
  }

  Future<void> _initCacheManager() async {
    _cacheManager = CustomCacheManager(
      Config(
        'webview_cache',
        stalePeriod: const Duration(days: 7),
        maxNrOfCacheObjects: 1000,
        repo: JsonCacheInfoRepository(databaseName: 'webview_cache'),
        fileService: HttpFileService(),
      ),
    );
  }

  Future<void> cacheWebContent(String url, String content, Map<String, String>? headers) async {
    if (!_isInitialized || _database == null) return;

    try {
      final now = DateTime.now().millisecondsSinceEpoch;
      final expiresAt = now + (7 * 24 * 60 * 60 * 1000); // 7 days
      
      final headersJson = headers != null ? json.encode(headers) : null;
      final etag = headers?['etag'];
      final lastModified = headers?['last-modified'];
      final contentType = headers?['content-type'];
      
      await _database!.insert(
        _cacheTable,
        {
          'url': url,
          'content': content,
          'headers': headersJson,
          'timestamp': now,
          'expires_at': expiresAt,
          'size': content.length,
          'content_type': contentType,
          'etag': etag,
          'last_modified': lastModified,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      print('Error caching web content: $e');
    }
  }

  Future<String?> getCachedContent(String url) async {
    if (!_isInitialized || _database == null) return null;

    try {
      final now = DateTime.now().millisecondsSinceEpoch;
      final result = await _database!.query(
        _cacheTable,
        where: 'url = ? AND expires_at > ?',
        whereArgs: [url, now],
        orderBy: 'timestamp DESC',
        limit: 1,
      );

      if (result.isNotEmpty) {
        return result.first['content'] as String?;
      }
    } catch (e) {
      print('Error getting cached content: $e');
    }
    
    return null;
  }

  Future<Map<String, String>?> getCachedHeaders(String url) async {
    if (!_isInitialized || _database == null) return null;

    try {
      final result = await _database!.query(
        _cacheTable,
        where: 'url = ?',
        whereArgs: [url],
        orderBy: 'timestamp DESC',
        limit: 1,
      );

      if (result.isNotEmpty) {
        final headersJson = result.first['headers'] as String?;
        if (headersJson != null) {
          return Map<String, String>.from(json.decode(headersJson));
        }
      }
    } catch (e) {
      print('Error getting cached headers: $e');
    }
    
    return null;
  }

  Future<void> preloadResources(List<String> urls) async {
    if (!_isInitialized || _cacheManager == null) return;

    for (final url in urls) {
      try {
        await _cacheManager!.getSingleFile(url);
      } catch (e) {
        print('Error preloading resource $url: $e');
      }
    }
  }

  Future<void> cleanupOldCache() async {
    if (!_isInitialized || _database == null) return;

    try {
      final now = DateTime.now().millisecondsSinceEpoch;
      await _database!.delete(
        _cacheTable,
        where: 'expires_at < ?',
        whereArgs: [now],
      );
    } catch (e) {
      print('Error cleaning up old cache: $e');
    }
  }

  Future<int> getCacheSize() async {
    if (!_isInitialized || _database == null) return 0;

    try {
      final result = await _database!.rawQuery(
        'SELECT SUM(size) as total_size FROM $_cacheTable',
      );
      return result.first['total_size'] as int? ?? 0;
    } catch (e) {
      print('Error getting cache size: $e');
      return 0;
    }
  }

  Future<void> clearAllCache() async {
    if (!_isInitialized) return;

    try {
      if (_database != null) {
        await _database!.delete(_cacheTable);
      }
      if (_cacheManager != null) {
        await _cacheManager!.emptyCache();
      }
    } catch (e) {
      print('Error clearing all cache: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getCacheStats() async {
    if (!_isInitialized || _database == null) return [];

    try {
      return await _database!.query(
        _cacheTable,
        columns: ['url', 'timestamp', 'size', 'content_type'],
        orderBy: 'timestamp DESC',
      );
    } catch (e) {
      print('Error getting cache stats: $e');
      return [];
    }
  }

  String generateCacheKey(String url) {
    final bytes = utf8.encode(url);
    final digest = md5.convert(bytes);
    return digest.toString();
  }

  Future<bool> isContentCached(String url) async {
    if (!_isInitialized || _database == null) return false;

    try {
      final result = await _database!.query(
        _cacheTable,
        where: 'url = ?',
        whereArgs: [url],
        limit: 1,
      );
      return result.isNotEmpty;
    } catch (e) {
      print('Error checking if content is cached: $e');
      return false;
    }
  }
}
