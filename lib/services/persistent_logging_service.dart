import 'dart:io';
import 'dart:convert';
import 'dart:developer' as developer;
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';

class PersistentLoggingService {
  static final PersistentLoggingService _instance =
      PersistentLoggingService._internal();
  factory PersistentLoggingService() => _instance;
  PersistentLoggingService._internal();

  late File _logFile;
  late File _backgroundLogFile;
  final DateFormat _dateFormat = DateFormat('yyyy-MM-dd HH:mm:ss.SSS');

  Future<void> initialize() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      _logFile = File('${directory.path}/wallpaper_app_logs.txt');
      _backgroundLogFile = File('${directory.path}/background_task_logs.txt');

      // Ensure files exist
      if (!await _logFile.exists()) {
        await _logFile.create(recursive: true);
        await _writeToFile(_logFile, '=== Wallpaper App Logs Started ===\n');
      }

      if (!await _backgroundLogFile.exists()) {
        await _backgroundLogFile.create(recursive: true);
        await _writeToFile(
            _backgroundLogFile, '=== Background Task Logs Started ===\n');
      }
    } catch (e) {
      developer.log('Failed to initialize persistent logging: $e');
    }
  }

  Future<void> _writeToFile(File file, String content) async {
    try {
      await file.writeAsString(content, mode: FileMode.append);
    } catch (e) {
      developer.log('Failed to write to log file: $e');
    }
  }

  String _formatLogEntry(String level, String category, String message,
      {Map<String, dynamic>? metadata}) {
    final timestamp = _dateFormat.format(DateTime.now());
    final metadataStr = metadata != null ? ' | ${jsonEncode(metadata)}' : '';
    return '[$timestamp] [$level] [$category] $message$metadataStr\n';
  }

  // Regular app logs
  Future<void> info(String message,
      {String category = 'General', Map<String, dynamic>? metadata}) async {
    final entry =
        _formatLogEntry('INFO', category, message, metadata: metadata);
    await _writeToFile(_logFile, entry);
    developer.log(message, name: category);
  }

  Future<void> warning(String message,
      {String category = 'General', Map<String, dynamic>? metadata}) async {
    final entry =
        _formatLogEntry('WARN', category, message, metadata: metadata);
    await _writeToFile(_logFile, entry);
    developer.log(message, name: category, level: 900);
  }

  Future<void> error(String message,
      {String category = 'General', Map<String, dynamic>? metadata}) async {
    final entry =
        _formatLogEntry('ERROR', category, message, metadata: metadata);
    await _writeToFile(_logFile, entry);
    developer.log(message, name: category, level: 1000);
  }

  // Background task specific logs
  Future<void> backgroundTaskStarted(
      String taskName, Map<String, dynamic> inputData) async {
    final entry = _formatLogEntry(
        'BACKGROUND', 'TaskStart', 'Task started: $taskName',
        metadata: inputData);
    await _writeToFile(_backgroundLogFile, entry);
    developer.log('Background task started: $taskName', name: 'BackgroundTask');
  }

  Future<void> backgroundTaskCompleted(String taskName, bool success,
      {String? error, int? duration}) async {
    final metadata = {
      'success': success,
      'duration_ms': duration,
      if (error != null) 'error': error,
    };
    final status = success ? 'SUCCESS' : 'FAILED';
    final entry = _formatLogEntry(
        'BACKGROUND', 'TaskEnd', 'Task $status: $taskName',
        metadata: metadata);
    await _writeToFile(_backgroundLogFile, entry);
    developer.log('Background task completed: $taskName - $status',
        name: 'BackgroundTask');
  }

  Future<void> backgroundWallpaperAttempt({
    required bool isPrivateMode,
    required String wallpaperType,
    required bool success,
    String? wallpaperPath,
    String? error,
    int? duration,
  }) async {
    final metadata = {
      'private_mode': isPrivateMode,
      'wallpaper_type': wallpaperType,
      'success': success,
      'duration_ms': duration,
      if (wallpaperPath != null) 'wallpaper_path': wallpaperPath,
      if (error != null) 'error': error,
    };
    final status = success ? 'SUCCESS' : 'FAILED';
    final entry = _formatLogEntry(
        'BACKGROUND', 'WallpaperRotation', 'Wallpaper rotation $status',
        metadata: metadata);
    await _writeToFile(_backgroundLogFile, entry);
  }

  Future<void> backgroundSystemInfo(Map<String, dynamic> systemInfo) async {
    final entry = _formatLogEntry(
        'BACKGROUND', 'SystemInfo', 'System information',
        metadata: systemInfo);
    await _writeToFile(_backgroundLogFile, entry);
  }

  // Read logs
  Future<String> getRecentLogs({int lines = 50}) async {
    try {
      if (!await _logFile.exists()) return 'No logs available';

      final content = await _logFile.readAsString();
      final allLines =
          content.split('\n').where((line) => line.isNotEmpty).toList();
      final recentLines = allLines.length > lines
          ? allLines.sublist(allLines.length - lines)
          : allLines;
      return recentLines.join('\n');
    } catch (e) {
      return 'Error reading logs: $e';
    }
  }

  Future<String> getBackgroundTaskLogs({int lines = 50}) async {
    try {
      if (!await _backgroundLogFile.exists()) {
        return 'No background task logs available';
      }

      final content = await _backgroundLogFile.readAsString();
      final allLines =
          content.split('\n').where((line) => line.isNotEmpty).toList();
      final recentLines = allLines.length > lines
          ? allLines.sublist(allLines.length - lines)
          : allLines;
      return recentLines.join('\n');
    } catch (e) {
      return 'Error reading background logs: $e';
    }
  }

  Future<Map<String, dynamic>> getBackgroundTaskStats() async {
    try {
      if (!await _backgroundLogFile.exists()) {
        return {
          'total_attempts': 0,
          'successful_attempts': 0,
          'failed_attempts': 0,
          'last_attempt': null,
          'last_success': null,
          'average_duration': null,
        };
      }

      final content = await _backgroundLogFile.readAsString();
      final lines = content
          .split('\n')
          .where((line) => line.contains('WallpaperRotation'))
          .toList();

      int totalAttempts = 0;
      int successfulAttempts = 0;
      int failedAttempts = 0;
      String? lastAttempt;
      String? lastSuccess;
      List<int> durations = [];

      for (final line in lines) {
        totalAttempts++;

        // Extract timestamp
        final timestampMatch = RegExp(r'\[(.*?)\]').firstMatch(line);
        if (timestampMatch != null) {
          lastAttempt = timestampMatch.group(1);
        }

        if (line.contains('SUCCESS')) {
          successfulAttempts++;
          if (timestampMatch != null) {
            lastSuccess = timestampMatch.group(1);
          }
        } else if (line.contains('FAILED')) {
          failedAttempts++;
        }

        // Extract duration
        final durationMatch = RegExp(r'"duration_ms":(\d+)').firstMatch(line);
        if (durationMatch != null) {
          durations.add(int.parse(durationMatch.group(1)!));
        }
      }

      return {
        'total_attempts': totalAttempts,
        'successful_attempts': successfulAttempts,
        'failed_attempts': failedAttempts,
        'success_rate': totalAttempts > 0
            ? (successfulAttempts / totalAttempts * 100).toStringAsFixed(1)
            : '0.0',
        'last_attempt': lastAttempt,
        'last_success': lastSuccess,
        'average_duration': durations.isNotEmpty
            ? (durations.reduce((a, b) => a + b) / durations.length).round()
            : null,
      };
    } catch (e) {
      return {'error': 'Failed to calculate stats: $e'};
    }
  }

  Future<void> clearLogs() async {
    try {
      if (await _logFile.exists()) {
        await _logFile.delete();
        await _logFile.create();
        await _writeToFile(_logFile, '=== Wallpaper App Logs Cleared ===\n');
      }

      if (await _backgroundLogFile.exists()) {
        await _backgroundLogFile.delete();
        await _backgroundLogFile.create();
        await _writeToFile(
            _backgroundLogFile, '=== Background Task Logs Cleared ===\n');
      }
    } catch (e) {
      developer.log('Failed to clear logs: $e');
    }
  }

  // Static constants for categories
  static const String categoryWallpaper = 'Wallpaper';
  static const String categoryAuth = 'Authentication';
  static const String categoryNetwork = 'Network';
  static const String categoryStorage = 'Storage';
  static const String categoryBackground = 'Background';
  static const String categoryUI = 'UI';
  static const String categoryPermissions = 'Permissions';
  static const String categoryGeneral = 'General';
  static const String categorySystem = 'System';
}
