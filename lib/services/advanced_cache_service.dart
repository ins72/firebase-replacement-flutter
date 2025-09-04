import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:crypto/crypto.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../utils/logger.dart';
import '../utils/error_handler.dart';

enum CacheStrategy {
  aggressive,    // Cache everything for maximum performance
  balanced,      // Balance between performance and storage
  conservative,  // Minimal caching for storage efficiency
  custom,        // User-defined strategy
}

enum CacheType {
  html,
  css,
  javascript,
  image,
  font,
  video,
  audio,
  other,
}

class CacheEntry {
  final String url;
  final String content;
  final Map<String, String> headers;
  final DateTime timestamp;
  final DateTime expiresAt;
  final int size;
  final String contentType;
  final String etag;
  final String lastModified;
  final CacheType type;
  final int accessCount;
  final DateTime lastAccessed;
  final int priority;

  CacheEntry({
    required this.url,
    required this.content,
    required this.headers,
    required this.timestamp,
    required this.expiresAt,
    required this.size,
    required this.contentType,
    required this.etag,
    required this.lastModified,
    required this.type,
    this.accessCount = 0,
    required this.lastAccessed,
    this.priority = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'url': url,
      'content': content,
      'headers': json.encode(headers),
      'timestamp': timestamp.millisecondsSinceEpoch,
      'expires_at': expiresAt.millisecondsSinceEpoch,
      'size': size,
      'content_type': contentType,
      'etag': etag,
      'last_modified': lastModified,
      'type': type.name,
      'access_count': accessCount,
      'last_accessed': lastAccessed.millisecondsSinceEpoch,
      'priority': priority,
    };
  }

  factory CacheEntry.fromMap(Map<String, dynamic> map) {
    return CacheEntry(
      url: map['url'],
      content: map['content'],
      headers: Map<String, String>.from(json.decode(map['headers'] ?? '{}')),
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp']),
      expiresAt: DateTime.fromMillisecondsSinceEpoch(map['expires_at']),
      size: map['size'] ?? 0,
      contentType: map['content_type'] ?? '',
      etag: map['etag'] ?? '',
      lastModified: map['last_modified'] ?? '',
      type: CacheType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => CacheType.other,
      ),
      accessCount: map['access_count'] ?? 0,
      lastAccessed: DateTime.fromMillisecondsSinceEpoch(map['last_accessed']),
      priority: map['priority'] ?? 0,
    );
  }

  bool get isExpired => DateTime.now().isAfter(expiresAt);
  bool get isStale => DateTime.now().isAfter(expiresAt.subtract(const Duration(hours: 1)));
  double get accessFrequency => accessCount / DateTime.now().difference(timestamp).inDays.clamp(1, 365);
}

class AdvancedCacheService {
  static final AdvancedCacheService _instance = AdvancedCacheService._internal();
  static AdvancedCacheService get instance => _instance;
  AdvancedCacheService._internal();

  static const String _cacheTable = 'advanced_cache';
  static const String _cacheVersion = '2.0';
  
  Database? _database;
  CustomCacheManager? _cacheManager;
  bool _isInitialized = false;
  CacheStrategy _strategy = CacheStrategy.balanced;
  int _maxCacheSize = 100 * 1024 * 1024; // 100MB
  int _maxCacheAge = 7; // days
  Timer? _cleanupTimer;
  StreamSubscription<ConnectivityResult>? _connectivitySubscription;

  bool get isInitialized => _isInitialized;
  CacheStrategy get strategy => _strategy;
  int get maxCacheSize => _maxCacheSize;
  int get maxCacheAge => _maxCacheAge;

  Future<void> initialize() async {
    try {
      await _initDatabase();
      await _initCacheManager();
      await _setupConnectivityListener();
      await _startCleanupTimer();
      _isInitialized = true;
      
      Logger.instance.logCacheEvent('AdvancedCacheService initialized', data: {
        'strategy': _strategy.name,
        'maxSize': _maxCacheSize,
        'maxAge': _maxCacheAge,
      });
    } catch (e) {
      ErrorHandler.handleCacheError('initialization', e);
      _isInitialized = false;
    }
  }

  Future<void> _initDatabase() async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final path = join(documentsDirectory.path, 'advanced_cache.db');
    
    _database = await openDatabase(
      path,
      version: 2,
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
            last_modified TEXT,
            type TEXT DEFAULT 'other',
            access_count INTEGER DEFAULT 0,
            last_accessed INTEGER NOT NULL,
            priority INTEGER DEFAULT 0
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) {
        if (oldVersion < 2) {
          db.execute('ALTER TABLE $_cacheTable ADD COLUMN type TEXT DEFAULT "other"');
          db.execute('ALTER TABLE $_cacheTable ADD COLUMN access_count INTEGER DEFAULT 0');
          db.execute('ALTER TABLE $_cacheTable ADD COLUMN last_accessed INTEGER NOT NULL DEFAULT 0');
          db.execute('ALTER TABLE $_cacheTable ADD COLUMN priority INTEGER DEFAULT 0');
        }
      },
    );
  }

  Future<void> _initCacheManager() async {
    _cacheManager = CustomCacheManager(
      Config(
        'advanced_cache',
        stalePeriod: Duration(days: _maxCacheAge),
        maxNrOfCacheObjects: 1000,
        repo: JsonCacheInfoRepository(databaseName: 'advanced_cache'),
        fileService: HttpFileService(),
      ),
    );
  }

  Future<void> _setupConnectivityListener() async {
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((result) {
      if (result != ConnectivityResult.none) {
        _preloadHighPriorityResources();
      }
    });
  }

  Future<void> _startCleanupTimer() async {
    _cleanupTimer = Timer.periodic(const Duration(hours: 6), (timer) {
      _performCleanup();
    });
  }

  CacheType _determineCacheType(String contentType, String url) {
    if (contentType.contains('text/html')) return CacheType.html;
    if (contentType.contains('text/css')) return CacheType.css;
    if (contentType.contains('application/javascript') || contentType.contains('text/javascript')) {
      return CacheType.javascript;
    }
    if (contentType.startsWith('image/')) return CacheType.image;
    if (contentType.contains('font/')) return CacheType.font;
    if (contentType.startsWith('video/')) return CacheType.video;
    if (contentType.startsWith('audio/')) return CacheType.audio;
    return CacheType.other;
  }

  int _calculatePriority(CacheType type, int accessCount, int size) {
    int priority = 0;
    
    // Type-based priority
    switch (type) {
      case CacheType.html:
        priority += 100;
        break;
      case CacheType.css:
      case CacheType.javascript:
        priority += 80;
        break;
      case CacheType.image:
        priority += 60;
        break;
      case CacheType.font:
        priority += 70;
        break;
      case CacheType.video:
      case CacheType.audio:
        priority += 40;
        break;
      case CacheType.other:
        priority += 20;
        break;
    }
    
    // Access count bonus
    priority += (accessCount * 2).clamp(0, 50);
    
    // Size penalty (smaller files get higher priority)
    priority -= (size / 1024 / 1024).round().clamp(0, 30);
    
    return priority.clamp(0, 200);
  }

  Future<void> cacheContent(
    String url,
    String content,
    Map<String, String> headers, {
    Duration? customExpiry,
    int? customPriority,
  }) async {
    if (!_isInitialized || _database == null) return;

    try {
      final contentType = headers['content-type'] ?? 'text/html';
      final type = _determineCacheType(contentType, url);
      final now = DateTime.now();
      final expiresAt = customExpiry != null 
          ? now.add(customExpiry)
          : now.add(Duration(days: _maxCacheAge));
      
      final entry = CacheEntry(
        url: url,
        content: content,
        headers: headers,
        timestamp: now,
        expiresAt: expiresAt,
        size: content.length,
        contentType: contentType,
        etag: headers['etag'] ?? '',
        lastModified: headers['last-modified'] ?? '',
        type: type,
        lastAccessed: now,
        priority: customPriority ?? _calculatePriority(type, 0, content.length),
      );

      await _database!.insert(
        _cacheTable,
        entry.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      Logger.instance.logCacheEvent('Content cached', data: {
        'url': url,
        'type': type.name,
        'size': content.length,
        'priority': entry.priority,
      });

      // Check if we need to clean up
      await _checkCacheSize();
    } catch (e) {
      ErrorHandler.handleCacheError('cacheContent', e);
    }
  }

  Future<String?> getCachedContent(String url) async {
    if (!_isInitialized || _database == null) return null;

    try {
      final result = await _database!.query(
        _cacheTable,
        where: 'url = ?',
        whereArgs: [url],
        limit: 1,
      );

      if (result.isNotEmpty) {
        final entry = CacheEntry.fromMap(result.first);
        
        if (entry.isExpired) {
          await _removeEntry(url);
          return null;
        }

        // Update access count and last accessed
        await _updateAccessInfo(url);
        
        Logger.instance.logCacheEvent('Cache hit', data: {
          'url': url,
          'type': entry.type.name,
          'accessCount': entry.accessCount + 1,
        });

        return entry.content;
      }
    } catch (e) {
      ErrorHandler.handleCacheError('getCachedContent', e);
    }
    
    return null;
  }

  Future<CacheEntry?> getCacheEntry(String url) async {
    if (!_isInitialized || _database == null) return null;

    try {
      final result = await _database!.query(
        _cacheTable,
        where: 'url = ?',
        whereArgs: [url],
        limit: 1,
      );

      if (result.isNotEmpty) {
        return CacheEntry.fromMap(result.first);
      }
    } catch (e) {
      ErrorHandler.handleCacheError('getCacheEntry', e);
    }
    
    return null;
  }

  Future<void> _updateAccessInfo(String url) async {
    if (!_isInitialized || _database == null) return;

    try {
      await _database!.rawUpdate(
        'UPDATE $_cacheTable SET access_count = access_count + 1, last_accessed = ? WHERE url = ?',
        [DateTime.now().millisecondsSinceEpoch, url],
      );
    } catch (e) {
      ErrorHandler.handleCacheError('_updateAccessInfo', e);
    }
  }

  Future<void> _removeEntry(String url) async {
    if (!_isInitialized || _database == null) return;

    try {
      await _database!.delete(
        _cacheTable,
        where: 'url = ?',
        whereArgs: [url],
      );
    } catch (e) {
      ErrorHandler.handleCacheError('_removeEntry', e);
    }
  }

  Future<void> _checkCacheSize() async {
    if (!_isInitialized || _database == null) return;

    try {
      final result = await _database!.rawQuery(
        'SELECT SUM(size) as total_size FROM $_cacheTable',
      );
      
      final totalSize = result.first['total_size'] as int? ?? 0;
      
      if (totalSize > _maxCacheSize) {
        await _performCleanup();
      }
    } catch (e) {
      ErrorHandler.handleCacheError('_checkCacheSize', e);
    }
  }

  Future<void> _performCleanup() async {
    if (!_isInitialized || _database == null) return;

    try {
      // Remove expired entries
      await _database!.delete(
        _cacheTable,
        where: 'expires_at < ?',
        whereArgs: [DateTime.now().millisecondsSinceEpoch],
      );

      // Remove low-priority entries if still over limit
      final result = await _database!.rawQuery(
        'SELECT SUM(size) as total_size FROM $_cacheTable',
      );
      
      final totalSize = result.first['total_size'] as int? ?? 0;
      
      if (totalSize > _maxCacheSize) {
        // Remove entries with lowest priority
        await _database!.rawDelete(
          'DELETE FROM $_cacheTable WHERE id IN ('
          'SELECT id FROM $_cacheTable ORDER BY priority ASC, last_accessed ASC '
          'LIMIT (SELECT COUNT(*) FROM $_cacheTable) / 4'
          ')',
        );
      }

      Logger.instance.logCacheEvent('Cache cleanup performed', data: {
        'remainingSize': totalSize,
        'maxSize': _maxCacheSize,
      });
    } catch (e) {
      ErrorHandler.handleCacheError('_performCleanup', e);
    }
  }

  Future<void> _preloadHighPriorityResources() async {
    if (!_isInitialized || _database == null) return;

    try {
      final result = await _database!.query(
        _cacheTable,
        where: 'priority > ? AND type IN (?, ?, ?)',
        whereArgs: [100, CacheType.css.name, CacheType.javascript.name, CacheType.font.name],
        orderBy: 'priority DESC',
        limit: 10,
      );

      for (final row in result) {
        final entry = CacheEntry.fromMap(row);
        if (!entry.isExpired) {
          // Preload the resource
          await _cacheManager?.getSingleFile(entry.url);
        }
      }
    } catch (e) {
      ErrorHandler.handleCacheError('_preloadHighPriorityResources', e);
    }
  }

  Future<void> setStrategy(CacheStrategy strategy) async {
    _strategy = strategy;
    
    switch (strategy) {
      case CacheStrategy.aggressive:
        _maxCacheSize = 500 * 1024 * 1024; // 500MB
        _maxCacheAge = 30; // 30 days
        break;
      case CacheStrategy.balanced:
        _maxCacheSize = 100 * 1024 * 1024; // 100MB
        _maxCacheAge = 7; // 7 days
        break;
      case CacheStrategy.conservative:
        _maxCacheSize = 50 * 1024 * 1024; // 50MB
        _maxCacheAge = 3; // 3 days
        break;
      case CacheStrategy.custom:
        // Keep current settings
        break;
    }

    Logger.instance.logCacheEvent('Cache strategy changed', data: {
      'strategy': strategy.name,
      'maxSize': _maxCacheSize,
      'maxAge': _maxCacheAge,
    });
  }

  Future<Map<String, dynamic>> getCacheStats() async {
    if (!_isInitialized || _database == null) return {};

    try {
      final totalSizeResult = await _database!.rawQuery(
        'SELECT SUM(size) as total_size FROM $_cacheTable',
      );
      
      final countResult = await _database!.rawQuery(
        'SELECT COUNT(*) as count FROM $_cacheTable',
      );
      
      final typeStats = await _database!.rawQuery(
        'SELECT type, COUNT(*) as count, SUM(size) as size FROM $_cacheTable GROUP BY type',
      );

      return {
        'totalSize': totalSizeResult.first['total_size'] ?? 0,
        'totalEntries': countResult.first['count'] ?? 0,
        'typeStats': typeStats,
        'strategy': _strategy.name,
        'maxSize': _maxCacheSize,
        'maxAge': _maxCacheAge,
      };
    } catch (e) {
      ErrorHandler.handleCacheError('getCacheStats', e);
      return {};
    }
  }

  Future<void> clearCache({CacheType? type}) async {
    if (!_isInitialized || _database == null) return;

    try {
      if (type != null) {
        await _database!.delete(
          _cacheTable,
          where: 'type = ?',
          whereArgs: [type.name],
        );
      } else {
        await _database!.delete(_cacheTable);
        await _cacheManager?.emptyCache();
      }

      Logger.instance.logCacheEvent('Cache cleared', data: {
        'type': type?.name ?? 'all',
      });
    } catch (e) {
      ErrorHandler.handleCacheError('clearCache', e);
    }
  }

  void dispose() {
    _cleanupTimer?.cancel();
    _connectivitySubscription?.cancel();
  }
}
