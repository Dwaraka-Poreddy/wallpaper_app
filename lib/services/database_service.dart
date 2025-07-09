import 'dart:async';
import 'dart:developer' as developer;
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/wallpaper.dart';
import '../models/app_log.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  static Database? _database;

  factory DatabaseService() => _instance;

  DatabaseService._internal();

  // Helper method to log errors without circular dependency
  void _logError(String message, {String? stackTrace}) {
    developer.log(
      message,
      name: 'DatabaseService',
      level: 1000, // Error level
      stackTrace: stackTrace != null ? StackTrace.fromString(stackTrace) : null,
    );
  }

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'wallpaper_app.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    // Create wallpapers table
    await db.execute('''
      CREATE TABLE wallpapers (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        path TEXT NOT NULL,
        type INTEGER NOT NULL,
        source INTEGER NOT NULL,
        createdAt INTEGER NOT NULL,
        lastUsed INTEGER,
        originalUrl TEXT,
        isFavorite INTEGER NOT NULL DEFAULT 0,
        tags TEXT
      )
    ''');

    // Create logs table
    await db.execute('''
      CREATE TABLE logs (
        id TEXT PRIMARY KEY,
        message TEXT NOT NULL,
        level INTEGER NOT NULL,
        timestamp INTEGER NOT NULL,
        stackTrace TEXT,
        metadata TEXT,
        category TEXT NOT NULL
      )
    ''');

    // Create indexes for better performance
    await db.execute('CREATE INDEX idx_wallpapers_type ON wallpapers(type)');
    await db.execute(
        'CREATE INDEX idx_wallpapers_created ON wallpapers(createdAt)');
    await db.execute('CREATE INDEX idx_logs_timestamp ON logs(timestamp)');
    await db.execute('CREATE INDEX idx_logs_level ON logs(level)');
    await db.execute('CREATE INDEX idx_logs_category ON logs(category)');
  }

  // Wallpaper CRUD operations
  Future<void> insertWallpaper(Wallpaper wallpaper) async {
    return _handleDatabaseOperation(() async {
      final db = await database;
      await db.insert('wallpapers', wallpaper.toJson());
    }, operationName: "wallpaper insertion");
  }

  Future<List<Wallpaper>> getAllWallpapers() async {
    return _handleDatabaseOperation(() async {
      final db = await database;
      final maps = await db.query('wallpapers', orderBy: 'createdAt DESC');

      final wallpapers = <Wallpaper>[];
      for (final map in maps) {
        try {
          final wallpaper = Wallpaper.fromJson(map);
          wallpapers.add(wallpaper);
        } catch (e, stack) {
          _logError(
            'Error parsing wallpaper: $e',
            stackTrace: stack.toString(),
          );
          // Skip invalid wallpaper rather than crashing
        }
      }
      return wallpapers;
    }, operationName: "get all wallpapers");
  }

  Future<List<Wallpaper>> getWallpapersByType(WallpaperType type) async {
    return _handleDatabaseOperation(() async {
      final db = await database;
      final maps = await db.query(
        'wallpapers',
        where: 'type = ?',
        whereArgs: [type.index],
        orderBy: 'createdAt DESC',
      );

      final wallpapers = <Wallpaper>[];
      for (final map in maps) {
        try {
          final wallpaper = Wallpaper.fromJson(map);
          wallpapers.add(wallpaper);
        } catch (e, stack) {
          _logError(
            'Error parsing wallpaper by type: $e',
            stackTrace: stack.toString(),
          );
          // Skip invalid wallpaper rather than crashing
        }
      }
      return wallpapers;
    }, operationName: "get wallpapers by type");
  }

  Future<Wallpaper?> getRandomWallpaper(WallpaperType type) async {
    return _handleDatabaseOperation(() async {
      final db = await database;
      final maps = await db.query(
        'wallpapers',
        where: 'type = ?',
        whereArgs: [type.index],
        orderBy: 'RANDOM()',
        limit: 1,
      );
      if (maps.isEmpty) return null;

      try {
        return Wallpaper.fromJson(maps.first);
      } catch (e, stack) {
        _logError(
          'Error parsing random wallpaper: $e',
          stackTrace: stack.toString(),
        );
        return null;
      }
    }, operationName: "get random wallpaper");
  }

  Future<Wallpaper?> getWallpaperById(String id) async {
    return _handleDatabaseOperation(() async {
      final db = await database;
      final maps = await db.query(
        'wallpapers',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (maps.isEmpty) return null;

      try {
        return Wallpaper.fromJson(maps.first);
      } catch (e, stack) {
        _logError(
          'Error parsing wallpaper by ID: $e',
          stackTrace: stack.toString(),
        );
        return null;
      }
    }, operationName: "get wallpaper by ID");
  }

  Future<void> updateWallpaper(Wallpaper wallpaper) async {
    return _handleDatabaseOperation(() async {
      final db = await database;
      await db.update(
        'wallpapers',
        wallpaper.toJson(),
        where: 'id = ?',
        whereArgs: [wallpaper.id],
      );
    }, operationName: "update wallpaper");
  }

  Future<void> deleteWallpaper(String id) async {
    return _handleDatabaseOperation(() async {
      final db = await database;
      await db.delete('wallpapers', where: 'id = ?', whereArgs: [id]);
    }, operationName: "delete wallpaper");
  }

  Future<void> updateWallpaperLastUsed(String id) async {
    return _handleDatabaseOperation(() async {
      final db = await database;
      await db.update(
        'wallpapers',
        {'lastUsed': DateTime.now().millisecondsSinceEpoch},
        where: 'id = ?',
        whereArgs: [id],
      );
    }, operationName: "update wallpaper last used");
  }

  // Log operations
  Future<void> insertLog(AppLog log) async {
    try {
      final db = await database;
      await db.insert('logs', log.toJson());
    } catch (e) {
      // Don't use _logError here to avoid potential recursion
      developer.log(
        'Error inserting log: $e',
        name: 'DatabaseService',
        level: 1000,
      );
    }
  }

  Future<List<AppLog>> getAllLogs({int? limit}) async {
    return _handleDatabaseOperation(() async {
      final db = await database;
      final maps = await db.query(
        'logs',
        orderBy: 'timestamp DESC',
        limit: limit,
      );

      final logs = <AppLog>[];
      for (final map in maps) {
        try {
          final log = AppLog.fromJson(map);
          logs.add(log);
        } catch (e, stack) {
          _logError(
            'Error parsing log: $e',
            stackTrace: stack.toString(),
          );
          // Skip invalid log rather than crashing
        }
      }
      return logs;
    }, operationName: "get all logs");
  }

  Future<List<AppLog>> getLogsByLevel(LogLevel level, {int? limit}) async {
    return _handleDatabaseOperation(() async {
      final db = await database;
      final maps = await db.query(
        'logs',
        where: 'level = ?',
        whereArgs: [level.index],
        orderBy: 'timestamp DESC',
        limit: limit,
      );

      final logs = <AppLog>[];
      for (final map in maps) {
        try {
          final log = AppLog.fromJson(map);
          logs.add(log);
        } catch (e, stack) {
          _logError(
            'Error parsing log by level: $e',
            stackTrace: stack.toString(),
          );
          // Skip invalid log rather than crashing
        }
      }
      return logs;
    }, operationName: "get logs by level");
  }

  Future<List<AppLog>> getLogsByCategory(String category, {int? limit}) async {
    return _handleDatabaseOperation(() async {
      final db = await database;
      final maps = await db.query(
        'logs',
        where: 'category = ?',
        whereArgs: [category],
        orderBy: 'timestamp DESC',
        limit: limit,
      );

      final logs = <AppLog>[];
      for (final map in maps) {
        try {
          final log = AppLog.fromJson(map);
          logs.add(log);
        } catch (e, stack) {
          _logError(
            'Error parsing log by category: $e',
            stackTrace: stack.toString(),
          );
          // Skip invalid log rather than crashing
        }
      }
      return logs;
    }, operationName: "get logs by category");
  }

  Future<void> clearLogs() async {
    return _handleDatabaseOperation(() async {
      final db = await database;
      await db.delete('logs');
    }, operationName: "clear logs");
  }

  Future<void> deleteOldLogs({int daysBefore = 30}) async {
    return _handleDatabaseOperation(() async {
      final db = await database;
      final cutoffTime = DateTime.now()
          .subtract(Duration(days: daysBefore))
          .millisecondsSinceEpoch;
      await db.delete('logs', where: 'timestamp < ?', whereArgs: [cutoffTime]);
    }, operationName: "delete old logs");
  }

  // Generic error handler for database operations
  Future<T> _handleDatabaseOperation<T>(
    Future<T> Function() operation, {
    required String operationName,
  }) async {
    try {
      return await operation();
    } catch (e, stack) {
      _logError(
        'Database operation failed: $operationName - $e',
        stackTrace: stack.toString(),
      );
      rethrow;
    }
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
