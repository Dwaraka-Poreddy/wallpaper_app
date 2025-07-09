import 'wallpaper_rotation_service.dart';
import 'settings_service.dart';
import 'logging_service.dart';

class BackgroundService {
  static final BackgroundService _instance = BackgroundService._internal();

  final WallpaperRotationService _rotationService = WallpaperRotationService();
  final LoggingService _logger = LoggingService();

  factory BackgroundService() => _instance;

  BackgroundService._internal();

  Future<void> initialize() async {
    try {
      await _rotationService.initialize();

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

      await _rotationService.updateSettings(settings);

      await _logger.info(
        'Wallpaper refresh scheduled',
        category: LoggingService.categoryBackground,
        metadata: {
          'enabled': settings.autoRefreshEnabled,
          'interval_seconds': settings.refreshIntervalSeconds,
        },
      );
    } catch (e) {
      await _logger.error(
        'Error scheduling wallpaper refresh: $e',
        category: LoggingService.categoryBackground,
        stackTrace: e.toString(),
      );
    }
  }

  Future<void> cancelWallpaperRefresh() async {
    try {
      await _rotationService.stopRotation();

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
}
