import 'dart:developer' as developer;
import 'package:uuid/uuid.dart';
import '../models/app_log.dart';
import 'database_service.dart';

class LoggingService {
  static final LoggingService _instance = LoggingService._internal();
  final DatabaseService _databaseService = DatabaseService();
  final Uuid _uuid = const Uuid();

  factory LoggingService() => _instance;

  LoggingService._internal();

  Future<void> debug(
    String message, {
    String category = 'General',
    Map<String, dynamic>? metadata,
  }) async {
    await _log(LogLevel.debug, message, category, metadata: metadata);
  }

  Future<void> info(
    String message, {
    String category = 'General',
    Map<String, dynamic>? metadata,
  }) async {
    await _log(LogLevel.info, message, category, metadata: metadata);
  }

  Future<void> warning(
    String message, {
    String category = 'General',
    Map<String, dynamic>? metadata,
  }) async {
    await _log(LogLevel.warning, message, category, metadata: metadata);
  }

  Future<void> error(
    String message, {
    String category = 'General',
    String? stackTrace,
    Map<String, dynamic>? metadata,
  }) async {
    await _log(
      LogLevel.error,
      message,
      category,
      stackTrace: stackTrace,
      metadata: metadata,
    );
  }

  Future<void> _log(
    LogLevel level,
    String message,
    String category, {
    String? stackTrace,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      // Log to console for development
      developer.log(
        message,
        name: category,
        level: _getLogLevelValue(level),
        stackTrace:
            stackTrace != null ? StackTrace.fromString(stackTrace) : null,
      );

      // Create log entry
      final log = AppLog(
        id: _uuid.v4(),
        message: message,
        level: level,
        timestamp: DateTime.now(),
        category: category,
        stackTrace: stackTrace,
        metadata: metadata,
      );

      // Save to database
      await _databaseService.insertLog(log);
    } catch (e) {
      // Fallback to console logging if database fails
      developer.log(
        'Failed to save log to database: $e',
        name: 'LoggingService',
        level: 1000, // Error level
      );
    }
  }

  int _getLogLevelValue(LogLevel level) {
    switch (level) {
      case LogLevel.debug:
        return 500;
      case LogLevel.info:
        return 800;
      case LogLevel.warning:
        return 900;
      case LogLevel.error:
        return 1000;
    }
  }

  Future<List<AppLog>> getAllLogs() async {
    return await _databaseService.getAllLogs();
  }

  Future<List<AppLog>> getLogsByCategory(String category) async {
    return await _databaseService.getLogsByCategory(category);
  }

  Future<List<AppLog>> getLogsByLevel(LogLevel level) async {
    return await _databaseService.getLogsByLevel(level);
  }

  Future<void> clearAllLogs() async {
    await _databaseService.clearLogs();
    await info('All logs cleared', category: 'LoggingService');
  }

  Future<void> clearOldLogs({int daysToKeep = 30}) async {
    final cutoffDate = DateTime.now().subtract(Duration(days: daysToKeep));
    await _databaseService.clearLogsOlderThan(cutoffDate);
    await info('Old logs cleared (older than $daysToKeep days)',
        category: 'LoggingService');
  }

  // Log categories constants
  static const String categoryWallpaper = 'Wallpaper';
  static const String categoryAuth = 'Authentication';
  static const String categoryNetwork = 'Network';
  static const String categoryStorage = 'Storage';
  static const String categoryBackground = 'Background';
  static const String categoryUI = 'UI';
  static const String categoryPermissions = 'Permissions';
  static const String categoryGeneral = 'General';
}
