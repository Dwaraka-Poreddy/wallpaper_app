import 'dart:async';
import 'dart:math';
import 'database_service.dart';
import 'wallpaper_service.dart';
import 'settings_service.dart';
import 'logging_service.dart';
import 'persistent_logging_service.dart';
import 'notification_service.dart';
import '../models/wallpaper.dart';
import '../models/app_settings.dart';

class WallpaperRotationService {
  static final WallpaperRotationService _instance =
      WallpaperRotationService._internal();

  final DatabaseService _databaseService = DatabaseService();
  final WallpaperService _wallpaperService = WallpaperService();
  final SettingsService _settingsService = SettingsService();
  final LoggingService _logger = LoggingService();
  final PersistentLoggingService _persistentLogger = PersistentLoggingService();
  final NotificationService _notificationService = NotificationService();

  Timer? _rotationTimer;
  AppSettings? _currentSettings;

  factory WallpaperRotationService() => _instance;

  WallpaperRotationService._internal();

  /// Initialize the wallpaper rotation service
  Future<void> initialize() async {
    try {
      await _logger.info(
        'Initializing wallpaper rotation service',
        category: LoggingService.categoryWallpaper,
      );

      // Load current settings
      _currentSettings = await _settingsService.getSettings();

      // Start rotation if enabled
      if (_currentSettings?.autoRefreshEnabled == true) {
        await startRotation();
      }

      await _logger.info(
        'Wallpaper rotation service initialized',
        category: LoggingService.categoryWallpaper,
        metadata: {
          'auto_refresh_enabled': _currentSettings?.autoRefreshEnabled,
          'interval_seconds': _currentSettings?.refreshIntervalSeconds,
        },
      );
    } catch (e) {
      await _logger.error(
        'Error initializing wallpaper rotation service: $e',
        category: LoggingService.categoryWallpaper,
        stackTrace: e.toString(),
      );
    }
  }

  /// Start automatic wallpaper rotation
  Future<void> startRotation() async {
    try {
      // Cancel existing timer if any
      await stopRotation();

      // Reload settings to get latest values
      _currentSettings = await _settingsService.getSettings();

      if (_currentSettings?.autoRefreshEnabled != true) {
        await _logger.info(
          'Auto refresh is disabled, not starting rotation',
          category: LoggingService.categoryWallpaper,
        );
        return;
      }

      final intervalSeconds = _currentSettings?.refreshIntervalSeconds ?? 1800;
      final intervalDuration = Duration(seconds: intervalSeconds);

      await _logger.info(
        'Starting wallpaper rotation',
        category: LoggingService.categoryWallpaper,
        metadata: {'interval_seconds': intervalSeconds},
      );

      // Log to persistent logger that foreground rotation is starting
      await _persistentLogger.info(
        'Starting foreground wallpaper rotation (timer-based)',
        category: 'ForegroundRotation',
        metadata: {
          'interval_seconds': intervalSeconds,
          'interval_minutes': (intervalSeconds / 60).ceil(),
          'rotation_type': _currentSettings?.wallpaperRotationType.toString(),
          'private_mode': _currentSettings?.privateModeEnabled,
          'note': 'Works with any interval when app is active/background'
        },
      );

      // Create timer for periodic rotation
      _rotationTimer = Timer.periodic(intervalDuration, (_) async {
        await _performRotation();
      });
    } catch (e) {
      await _logger.error(
        'Error starting wallpaper rotation: $e',
        category: LoggingService.categoryWallpaper,
        stackTrace: e.toString(),
      );

      await _persistentLogger.error(
        'Failed to start foreground wallpaper rotation',
        category: 'ForegroundRotation',
        metadata: {
          'error': e.toString(),
        },
      );
    }
  }

  /// Stop automatic wallpaper rotation
  Future<void> stopRotation() async {
    try {
      if (_rotationTimer != null) {
        _rotationTimer!.cancel();
        _rotationTimer = null;

        await _logger.info(
          'Wallpaper rotation stopped',
          category: LoggingService.categoryWallpaper,
        );

        await _persistentLogger.info(
          'Foreground wallpaper rotation stopped',
          category: 'ForegroundRotation',
        );
      }
    } catch (e) {
      await _logger.error(
        'Error stopping wallpaper rotation: $e',
        category: LoggingService.categoryWallpaper,
        stackTrace: e.toString(),
      );

      await _persistentLogger.error(
        'Failed to stop foreground wallpaper rotation',
        category: 'ForegroundRotation',
        metadata: {
          'error': e.toString(),
        },
      );
    }
  }

  /// Update rotation settings and restart if necessary
  Future<void> updateSettings(AppSettings settings) async {
    try {
      _currentSettings = settings;

      await _logger.info(
        'Updating wallpaper rotation settings',
        category: LoggingService.categoryWallpaper,
        metadata: {
          'auto_refresh_enabled': settings.autoRefreshEnabled,
          'interval_seconds': settings.refreshIntervalSeconds,
        },
      );

      if (settings.autoRefreshEnabled) {
        await startRotation(); // This will restart the timer with new interval
      } else {
        await stopRotation();
      }
    } catch (e) {
      await _logger.error(
        'Error updating wallpaper rotation settings: $e',
        category: LoggingService.categoryWallpaper,
        stackTrace: e.toString(),
      );
    }
  }

  /// Perform a single wallpaper rotation
  Future<void> _performRotation() async {
    try {
      await _logger.info(
        'Performing automatic wallpaper rotation',
        category: LoggingService.categoryWallpaper,
      );

      // Get current settings
      final settings = await _settingsService.getSettings();

      // Get available wallpapers based on rotation type setting
      final allWallpapers = await _databaseService.getAllWallpapers();
      List<Wallpaper> availableWallpapers = [];

      switch (settings.wallpaperRotationType) {
        case WallpaperRotationType.publicOnly:
          availableWallpapers = allWallpapers
              .where((w) => w.type == WallpaperType.public)
              .toList();
          await _logger.info(
            'Using only public wallpapers for rotation',
            category: LoggingService.categoryWallpaper,
          );
          break;

        case WallpaperRotationType.privateOnly:
          if (settings.privateModeEnabled) {
            availableWallpapers = allWallpapers
                .where((w) => w.type == WallpaperType.private)
                .toList();
            await _logger.info(
              'Using only private wallpapers for rotation',
              category: LoggingService.categoryWallpaper,
            );
          } else {
            // Fallback to public if private mode is disabled
            availableWallpapers = allWallpapers
                .where((w) => w.type == WallpaperType.public)
                .toList();
            await _logger.warning(
              'Private mode disabled, falling back to public wallpapers',
              category: LoggingService.categoryWallpaper,
            );
          }
          break;

        case WallpaperRotationType.mixed:
          if (settings.privateModeEnabled) {
            availableWallpapers = allWallpapers.toList(); // Include both types
            await _logger.info(
              'Using mixed wallpapers (public and private) for rotation',
              category: LoggingService.categoryWallpaper,
            );
          } else {
            // Fallback to public if private mode is disabled
            availableWallpapers = allWallpapers
                .where((w) => w.type == WallpaperType.public)
                .toList();
            await _logger.warning(
              'Private mode disabled, using only public wallpapers',
              category: LoggingService.categoryWallpaper,
            );
          }
          break;
      }

      if (availableWallpapers.isEmpty) {
        await _logger.warning(
          'No wallpapers available for rotation',
          category: LoggingService.categoryWallpaper,
          metadata: {'rotation_type': settings.wallpaperRotationType.name},
        );
        return;
      }

      // Select a random wallpaper
      final random = Random();
      final selectedWallpaper =
          availableWallpapers[random.nextInt(availableWallpapers.length)];

      // Set both wallpaper and lock screen
      await _setWallpaperBoth(selectedWallpaper);

      await _logger.info(
        'Automatic wallpaper rotation completed',
        category: LoggingService.categoryWallpaper,
        metadata: {
          'wallpaper_name': selectedWallpaper.name,
          'wallpaper_type': selectedWallpaper.type.name,
        },
      );
    } catch (e) {
      await _logger.error(
        'Error during automatic wallpaper rotation: $e',
        category: LoggingService.categoryWallpaper,
        stackTrace: e.toString(),
      );
    }
  }

  /// Set wallpaper for both home screen and lock screen
  Future<void> _setWallpaperBoth(Wallpaper wallpaper) async {
    try {
      // Set home screen wallpaper
      await _wallpaperService.setWallpaper(wallpaper.path, isLockScreen: false);

      // Set lock screen wallpaper
      await _wallpaperService.setWallpaper(wallpaper.path, isLockScreen: true);

      // Update last used timestamp
      await _databaseService.updateWallpaperLastUsed(wallpaper.id);

      // Show notification for automatic rotation if enabled
      final settings = await _settingsService.getSettings();
      if (settings.enableNotifications) {
        await _notificationService.showWallpaperUpdateNotification(
          wallpaper: wallpaper,
          updateType: 'Both',
          isFromBackground: true,
        );
      }
    } catch (e) {
      await _logger.error(
        'Error setting wallpaper for both screens: $e',
        category: LoggingService.categoryWallpaper,
        stackTrace: e.toString(),
      );
      rethrow;
    }
  }

  /// Trigger an immediate rotation (useful for testing)
  Future<void> rotateNow() async {
    await _performRotation();
  }

  /// Check if rotation is currently active
  bool get isRotationActive =>
      _rotationTimer != null && _rotationTimer!.isActive;

  /// Get current rotation interval in minutes
  int get currentIntervalMinutes =>
      _currentSettings?.refreshIntervalSeconds ?? 1800;

  /// Get time until next rotation (if active)
  Duration? get timeUntilNextRotation {
    if (_rotationTimer == null) return null;

    // Note: Timer doesn't provide direct access to remaining time
    // This is an approximation and may not be perfectly accurate
    return Duration(minutes: currentIntervalMinutes);
  }

  /// Dispose of the service and clean up resources
  Future<void> dispose() async {
    try {
      await stopRotation();
      await _logger.info(
        'Wallpaper rotation service disposed',
        category: LoggingService.categoryWallpaper,
      );
    } catch (e) {
      await _logger.error(
        'Error disposing wallpaper rotation service: $e',
        category: LoggingService.categoryWallpaper,
        stackTrace: e.toString(),
      );
    }
  }
}
