import 'package:workmanager/workmanager.dart';
import '../models/wallpaper.dart';
import 'settings_service.dart';
import 'wallpaper_service.dart';
import 'logging_service.dart';

class BackgroundService {
  static final BackgroundService _instance = BackgroundService._internal();
  static const String _taskName = 'wallpaper_auto_refresh';

  factory BackgroundService() => _instance;

  BackgroundService._internal();

  Future<void> initialize() async {
    try {
      await Workmanager().initialize(
        callbackDispatcher,
        isInDebugMode: false,
      );

      final logger = LoggingService();
      await logger.info(
        'Background service initialized',
        category: LoggingService.categoryBackground,
      );
    } catch (e) {
      final logger = LoggingService();
      await logger.error(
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

      await Workmanager().registerPeriodicTask(
        _taskName,
        _taskName,
        frequency: Duration(minutes: settings.refreshIntervalMinutes),
        constraints: Constraints(
          networkType: settings.downloadOnWifiOnly
              ? NetworkType.unmetered
              : NetworkType.connected,
        ),
      );

      final logger = LoggingService();
      await logger.info(
        'Wallpaper refresh scheduled every ${settings.refreshIntervalMinutes} minutes',
        category: LoggingService.categoryBackground,
      );
    } catch (e) {
      final logger = LoggingService();
      await logger.error(
        'Error scheduling wallpaper refresh: $e',
        category: LoggingService.categoryBackground,
        stackTrace: e.toString(),
      );
    }
  }

  Future<void> cancelWallpaperRefresh() async {
    try {
      await Workmanager().cancelByUniqueName(_taskName);

      final logger = LoggingService();
      await logger.info(
        'Wallpaper refresh cancelled',
        category: LoggingService.categoryBackground,
      );
    } catch (e) {
      final logger = LoggingService();
      await logger.error(
        'Error cancelling wallpaper refresh: $e',
        category: LoggingService.categoryBackground,
        stackTrace: e.toString(),
      );
    }
  }

  Future<void> updateSchedule() async {
    await cancelWallpaperRefresh();
    await scheduleWallpaperRefresh();
  }
}

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      final logger = LoggingService();
      await logger.info(
        'Background task started: $task',
        category: LoggingService.categoryBackground,
      );

      if (task == BackgroundService._taskName) {
        await _performWallpaperRefresh();
      }

      await logger.info(
        'Background task completed: $task',
        category: LoggingService.categoryBackground,
      );

      return Future.value(true);
    } catch (e) {
      final logger = LoggingService();
      await logger.error(
        'Background task failed: $task - $e',
        category: LoggingService.categoryBackground,
        stackTrace: e.toString(),
      );
      return Future.value(false);
    }
  });
}

Future<void> _performWallpaperRefresh() async {
  try {
    final settingsService = SettingsService();
    final wallpaperService = WallpaperService();
    final logger = LoggingService();

    final settings = await settingsService.getSettings();

    if (!settings.autoRefreshEnabled) {
      await logger.info(
        'Auto refresh is disabled, skipping wallpaper update',
        category: LoggingService.categoryBackground,
      );
      return;
    }

    // Determine which collection to use based on private mode
    final wallpaperType = settings.privateModeEnabled
        ? WallpaperType.private
        : WallpaperType.public;

    await logger.info(
      'Setting random wallpaper from ${wallpaperType.name} collection',
      category: LoggingService.categoryBackground,
    );

    // Set random wallpaper for both home and lock screen
    final wallpaperSet =
        await wallpaperService.setRandomBothWallpapers(wallpaperType);

    if (wallpaperSet != null) {
      await logger.info(
        'Wallpaper refreshed successfully: ${wallpaperSet.name}',
        category: LoggingService.categoryBackground,
      );
    } else {
      await logger.warning(
        'Failed to refresh wallpaper',
        category: LoggingService.categoryBackground,
      );
    }
  } catch (e) {
    final logger = LoggingService();
    await logger.error(
      'Error in wallpaper refresh: $e',
      category: LoggingService.categoryBackground,
      stackTrace: e.toString(),
    );
  }
}
