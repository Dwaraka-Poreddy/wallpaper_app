import 'wallpaper_rotation_service.dart';
import 'wallpaper_background_task.dart';
import 'settings_service.dart';
import 'logging_service.dart';
import 'persistent_logging_service.dart';

class BackgroundService {
  static final BackgroundService _instance = BackgroundService._internal();

  final WallpaperRotationService _rotationService = WallpaperRotationService();
  final LoggingService _logger = LoggingService();
  final PersistentLoggingService _persistentLogger = PersistentLoggingService();

  factory BackgroundService() => _instance;

  BackgroundService._internal();

  Future<void> initialize() async {
    try {
      await _rotationService.initialize();

      // Initialize the background task system
      WallpaperBackgroundTask.initialize();

      await _logger.info(
        'Background service initialized',
        category: LoggingService.categoryBackground,
      );
    } catch (e) {
      await _logger.error(
        'Error initializing background service: $e',
        category: LoggingService.categoryBackground,
        stackTrace: e.toString(),
      );
    }
  }

  Future<void> scheduleWallpaperRefresh() async {
    try {
      final settingsService = SettingsService();
      final settings = await settingsService.getSettings();

      if (!settings.autoRefreshEnabled) {
        await cancelWallpaperRefresh();
        return;
      }

      // Log the scheduling attempt with enforcement info
      final intervalMinutes = (settings.refreshIntervalSeconds / 60).ceil();
      final isEnforced = intervalMinutes < 15;

      await _persistentLogger.info(
        'Scheduling background wallpaper refresh',
        category: 'BackgroundScheduling',
        metadata: {
          'requested_interval_seconds': settings.refreshIntervalSeconds,
          'requested_minutes': intervalMinutes,
          'will_be_enforced_to_15min': isEnforced,
          'rotation_type': settings.wallpaperRotationType.toString(),
          'private_mode': settings.privateModeEnabled,
        },
      );

      // Add comprehensive system info
      await _persistentLogger.info(
        'System Background Task Info',
        category: 'BackgroundScheduling',
        metadata: {
          'android_limitation':
              'WorkManager minimum is 15 minutes when app is killed',
          'battery_optimization': 'May prevent background execution entirely',
          'device_sleep': 'Background tasks may not run when device is locked',
          'recommendation':
              'Use 15+ minute intervals for reliable background rotation',
          'current_behavior': isEnforced
              ? 'Interval enforced from ${settings.refreshIntervalSeconds}s to 15min'
              : 'Interval ${intervalMinutes}min will be respected',
        },
      );

      // Use both the in-app rotation service and background task
      await _rotationService.updateSettings(settings);

      // Schedule background task for when app is killed
      await WallpaperBackgroundTask.schedulePeriodicTask(
        intervalSeconds: settings.refreshIntervalSeconds,
        replaceExisting: true,
      );

      // Log successful scheduling
      await _persistentLogger.info(
        'Background task scheduled successfully',
        category: 'BackgroundScheduling',
        metadata: {
          'workmanager_task_id': 'wallpaperRotation',
          'next_expected_run':
              'Approximately ${isEnforced ? 15 : intervalMinutes} minutes from now',
          'reliability_note':
              'Background execution depends on device battery settings',
        },
      );

      await _logger.info(
        'Wallpaper refresh scheduled',
        category: LoggingService.categoryBackground,
        metadata: {
          'enabled': settings.autoRefreshEnabled,
          'interval_seconds': settings.refreshIntervalSeconds,
          'enforced_to_15min': isEnforced,
        },
      );
    } catch (e) {
      await _logger.error(
        'Error scheduling wallpaper refresh: $e',
        category: LoggingService.categoryBackground,
        stackTrace: e.toString(),
      );

      await _persistentLogger.error(
        'Failed to schedule background wallpaper refresh',
        category: 'BackgroundScheduling',
        metadata: {
          'error': e.toString(),
        },
      );
    }
  }

  Future<void> cancelWallpaperRefresh() async {
    try {
      await _rotationService.stopRotation();
      await WallpaperBackgroundTask.cancelPeriodicTask();

      await _persistentLogger.info(
        'Background wallpaper refresh cancelled',
        category: 'BackgroundScheduling',
        metadata: {
          'timestamp': DateTime.now().toIso8601String(),
        },
      );

      await _logger.info(
        'Wallpaper refresh cancelled',
        category: LoggingService.categoryBackground,
      );
    } catch (e) {
      await _logger.error(
        'Error cancelling wallpaper refresh: $e',
        category: LoggingService.categoryBackground,
        stackTrace: e.toString(),
      );
    }
  }

  /// Trigger an immediate wallpaper rotation
  Future<void> rotateWallpaperNow() async {
    try {
      await _rotationService.rotateNow();

      // Manual rotation is handled by the foreground service only
      // Background tasks run on their scheduled intervals (15+ minutes)
      await _logger.info(
        'Manual wallpaper rotation triggered',
        category: LoggingService.categoryBackground,
      );
    } catch (e) {
      await _logger.error(
        'Error during manual wallpaper rotation: $e',
        category: LoggingService.categoryBackground,
        stackTrace: e.toString(),
      );
    }
  }

  /// Check if wallpaper rotation is currently active
  bool get isRotationActive => _rotationService.isRotationActive;

  /// Get current rotation interval in minutes
  int get currentIntervalMinutes => _rotationService.currentIntervalMinutes;

  /// Get time until next rotation (if active)
  Duration? get timeUntilNextRotation => _rotationService.timeUntilNextRotation;

  /// Dispose of the service and clean up resources
  Future<void> dispose() async {
    try {
      await _rotationService.dispose();

      // Cancel all background tasks
      await WallpaperBackgroundTask.cancelAllTasks();

      await _logger.info(
        'Background service disposed',
        category: LoggingService.categoryBackground,
      );
    } catch (e) {
      await _logger.error(
        'Error disposing background service: $e',
        category: LoggingService.categoryBackground,
        stackTrace: e.toString(),
      );
    }
  }

  Future<Map<String, dynamic>> getBackgroundTaskStatus() async {
    try {
      final settingsService = SettingsService();
      final settings = await settingsService.getSettings();
      final intervalMinutes = (settings.refreshIntervalSeconds / 60).ceil();
      final isEnforced = intervalMinutes < 15;

      return {
        'auto_refresh_enabled': settings.autoRefreshEnabled,
        'requested_interval_seconds': settings.refreshIntervalSeconds,
        'requested_interval_minutes': intervalMinutes,
        'enforced_to_15_minutes': isEnforced,
        'actual_interval_minutes': isEnforced ? 15 : intervalMinutes,
        'rotation_type': settings.wallpaperRotationType.toString(),
        'private_mode_enabled': settings.privateModeEnabled,
        'background_task_active': settings.autoRefreshEnabled,
        'system_limitations': {
          'android_workmanager_minimum': '15 minutes when app is killed',
          'battery_optimization': 'May prevent execution entirely',
          'device_sleep_mode': 'Background tasks may not run when locked',
        },
        'recommendations': isEnforced
            ? ['Set interval to 15+ minutes for reliable background rotation']
            : ['Background rotation should work as configured'],
      };
    } catch (e) {
      return {
        'error': e.toString(),
        'status': 'Unable to determine background task status',
      };
    }
  }
}
