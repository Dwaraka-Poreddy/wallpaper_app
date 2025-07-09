import 'dart:async';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/wallpaper.dart';
import '../models/app_log.dart';
import '../services/logging_service.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  static Database? _database;

  factory DatabaseService() => _instance;

  DatabaseService._internal();

  final LoggingService _logger = LoggingService();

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
          _logger.error(
            'Error parsing wallpaper: $e',
            category: LoggingService.categoryWallpaper,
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
          _logger.error(
            'Error parsing wallpaper by type: $e',
            category: LoggingService.categoryWallpaper,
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
        _logger.error(
          'Error parsing random wallpaper: $e',
          category: LoggingService.categoryWallpaper,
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
        _logger.error(
          'Error parsing wallpaper by ID: $e',
          category: LoggingService.categoryWallpaper,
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

  // Log CRUD operations
  Future<void> insertLog(AppLog log) async {
    return _handleDatabaseOperation(() async {
      final db = await database;
      final logData = log.toJson();

      // Ensure metadata is stored as a string
      if (logData['metadata'] != null && logData['metadata'] is Map) {
        logData['metadata'] = logData['metadata'].toString();
      }

      await db.insert('logs', logData);
    }, operationName: "log insertion");
  }

  Future<List<AppLog>> getAllLogs() async {
    return _handleDatabaseOperation(() async {
      final db = await database;
      final maps = await db.query('logs', orderBy: 'timestamp DESC');
      try {
        return maps.map((map) => AppLog.fromJson(map)).toList();
      } catch (e, stack) {
        _logger.error(
          'Error parsing logs: $e',
          category: LoggingService.categoryGeneral,
          stackTrace: stack.toString(),
        );
        // Return an empty list rather than crashing on parse errors
        return [];
      }
    }, operationName: "get all logs");
  }

  Future<List<AppLog>> getLogsByCategory(String category) async {
    return _handleDatabaseOperation(() async {
      final db = await database;
      final maps = await db.query(
        'logs',
        where: 'category = ?',
        whereArgs: [category],
        orderBy: 'timestamp DESC',
      );
      try {
        return maps.map((map) => AppLog.fromJson(map)).toList();
      } catch (e, stack) {
        _logger.error(
          'Error parsing logs by category: $e',
          category: LoggingService.categoryGeneral,
          stackTrace: stack.toString(),
        );
        return [];
      }
    }, operationName: "get logs by category");
  }

  Future<List<AppLog>> getLogsByLevel(LogLevel level) async {
    return _handleDatabaseOperation(() async {
      final db = await database;
      final maps = await db.query(
        'logs',
        where: 'level = ?',
        whereArgs: [level.index],
        orderBy: 'timestamp DESC',
      );
      try {
        return maps.map((map) => AppLog.fromJson(map)).toList();
      } catch (e, stack) {
        _logger.error(
          'Error parsing logs by level: $e',
          category: LoggingService.categoryGeneral,
          stackTrace: stack.toString(),
        );
        return [];
      }
    }, operationName: "get logs by level");
  }

  Future<void> clearLogs() async {
    return _handleDatabaseOperation(() async {
      final db = await database;
      await db.delete('logs');
    }, operationName: "clear logs");
  }

  Future<void> clearLogsOlderThan(DateTime date) async {
    return _handleDatabaseOperation(() async {
      final db = await database;
      await db.delete(
        'logs',
        where: 'timestamp < ?',
        whereArgs: [date.millisecondsSinceEpoch],
      );
    }, operationName: "clear old logs");
  }

  Future<void> close() async {
    return _handleDatabaseOperation(() async {
      final db = await database;
      await db.close();
    }, operationName: "close database");
  }

  // Helper method for error handling in database operations
  Future<T> _handleDatabaseOperation<T>(Future<T> Function() operation,
      {String operationName = "database operation"}) async {
    try {
      return await operation();
    } catch (e, stackTrace) {
      // Log the error using the logging service
      _logger.error(
        'Database error during $operationName: $e',
        category: LoggingService.categoryGeneral,
        stackTrace: stackTrace.toString(),
      );
      rethrow; // Rethrow to allow proper handling by callers
    }
  }
}
