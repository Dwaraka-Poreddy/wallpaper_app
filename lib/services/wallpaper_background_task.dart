import 'dart:developer' as developer;
import 'package:workmanager/workmanager.dart';
import 'database_service.dart';
import 'settings_service.dart';
import 'wallpaper_service.dart';
import 'persistent_logging_service.dart';
import 'notification_service.dart';
import '../models/wallpaper.dart';
import '../models/app_settings.dart';
import 'dart:math';

class WallpaperBackgroundTask {
  static const String taskName = "wallpaperRotationTask";
  static const String uniqueName = "wallpaperRotation";

  static void initialize() {
    Workmanager().initialize(
      callbackDispatcher,
      isInDebugMode: false, // Set to false for production
    );
  }

  static Future<void> schedulePeriodicTask({
    required int intervalSeconds,
    required bool replaceExisting,
  }) async {
    try {
      if (replaceExisting) {
        await Workmanager().cancelByUniqueName(uniqueName);
      }

      // Enforce 15-minute minimum for background tasks (Android WorkManager limitation)
      final intervalMinutes = (intervalSeconds / 60).ceil();
      final actualIntervalMinutes = intervalMinutes < 15 ? 15 : intervalMinutes;

      // Log the enforcement for transparency
      final persistentLogger = PersistentLoggingService();
      await persistentLogger.initialize();

      if (intervalMinutes < 15) {
        await persistentLogger.info(
          'Enforcing 15-minute minimum for background task',
          category: 'BackgroundScheduling',
          metadata: {
            'requested_interval_seconds': intervalSeconds,
            'requested_minutes': intervalMinutes,
            'enforced_minutes': actualIntervalMinutes,
            'reason': 'Android WorkManager limitation'
          },
        );
      }

      await Workmanager().registerPeriodicTask(
        uniqueName,
        taskName,
        frequency: Duration(minutes: actualIntervalMinutes),
        constraints: Constraints(
          networkType: NetworkType.not_required,
          requiresBatteryNotLow: false,
          requiresCharging: false,
          requiresDeviceIdle: false,
          requiresStorageNotLow: false,
        ),
        backoffPolicy: BackoffPolicy.linear,
        backoffPolicyDelay: const Duration(minutes: 1),
        inputData: {
          'requested_interval_seconds': intervalSeconds,
          'actual_interval_minutes': actualIntervalMinutes,
          'enforced_minimum': intervalMinutes < 15,
        },
      );

      developer.log(
        'Scheduled periodic wallpaper task: requested ${intervalSeconds}s, actual ${actualIntervalMinutes}m',
        name: 'WallpaperBackgroundTask',
      );
    } catch (e) {
      developer.log(
        'Error scheduling periodic task: $e',
        name: 'WallpaperBackgroundTask',
        error: e,
      );
    }
  }

  static Future<void> cancelAllTasks() async {
    try {
      await Workmanager().cancelAll();
      developer.log(
        'Cancelled all wallpaper background tasks',
        name: 'WallpaperBackgroundTask',
      );
    } catch (e) {
      developer.log(
        'Error cancelling tasks: $e',
        name: 'WallpaperBackgroundTask',
        error: e,
      );
    }
  }

  static Future<void> cancelPeriodicTask() async {
    try {
      await Workmanager().cancelByUniqueName(uniqueName);
      developer.log(
        'Cancelled periodic wallpaper task',
        name: 'WallpaperBackgroundTask',
      );
    } catch (e) {
      developer.log(
        'Error cancelling periodic task: $e',
        name: 'WallpaperBackgroundTask',
        error: e,
      );
    }
  }
}

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    final startTime = DateTime.now();
    final persistentLogger = PersistentLoggingService();
    await persistentLogger.initialize();

    try {
      await persistentLogger.backgroundTaskStarted(task, inputData ?? {});

      developer.log(
        'Background task started: $task',
        name: 'WallpaperBackgroundTask',
      );

      // Initialize services
      final settingsService = SettingsService();
      final databaseService = DatabaseService();
      final wallpaperService = WallpaperService();
      final notificationService = NotificationService();

      // Initialize notification service
      await notificationService.initialize();

      // Get current settings
      final settings = await settingsService.getSettings();

      await persistentLogger.backgroundSystemInfo({
        'task': task,
        'auto_refresh_enabled': settings.autoRefreshEnabled,
        'rotation_type': settings.wallpaperRotationType.toString(),
        'private_mode': settings.privateModeEnabled,
        'interval_seconds': settings.refreshIntervalSeconds,
        'android_version': 'Unknown', // Could be enhanced
        'battery_optimized': 'Unknown', // Could be enhanced
      });

      if (!settings.autoRefreshEnabled) {
        await persistentLogger.backgroundWallpaperAttempt(
          isPrivateMode: settings.privateModeEnabled,
          wallpaperType: 'SKIPPED',
          success: false,
          error: 'Auto refresh is disabled',
          duration: DateTime.now().difference(startTime).inMilliseconds,
        );

        developer.log(
          'Auto refresh disabled, skipping task',
          name: 'WallpaperBackgroundTask',
        );
        return Future.value(true);
      }

      // Get available wallpapers based on rotation type
      final allWallpapers = await databaseService.getAllWallpapers();
      List<Wallpaper> availableWallpapers = [];

      switch (settings.wallpaperRotationType) {
        case WallpaperRotationType.publicOnly:
          availableWallpapers = allWallpapers
              .where((w) => w.type == WallpaperType.public)
              .toList();
          break;

        case WallpaperRotationType.privateOnly:
          if (settings.privateModeEnabled) {
            availableWallpapers = allWallpapers
                .where((w) => w.type == WallpaperType.private)
                .toList();
          } else {
            availableWallpapers = allWallpapers
                .where((w) => w.type == WallpaperType.public)
                .toList();
          }
          break;

        case WallpaperRotationType.mixed:
          if (settings.privateModeEnabled) {
            availableWallpapers = allWallpapers.toList();
          } else {
            availableWallpapers = allWallpapers
                .where((w) => w.type == WallpaperType.public)
                .toList();
          }
          break;
      }

      if (availableWallpapers.isEmpty) {
        await persistentLogger.backgroundWallpaperAttempt(
          isPrivateMode: settings.privateModeEnabled,
          wallpaperType: settings.wallpaperRotationType.toString(),
          success: false,
          error: 'No wallpapers available for rotation',
          duration: DateTime.now().difference(startTime).inMilliseconds,
        );

        developer.log(
          'No wallpapers available for rotation',
          name: 'WallpaperBackgroundTask',
        );
        return Future.value(true);
      }

      // Select a random wallpaper
      final random = Random();
      final selectedWallpaper =
          availableWallpapers[random.nextInt(availableWallpapers.length)];

      try {
        // Set wallpaper (both home and lock screen)
        await wallpaperService.setWallpaper(
          selectedWallpaper.path,
          isLockScreen: false,
        );

        // Set lock screen wallpaper
        await wallpaperService.setWallpaper(
          selectedWallpaper.path,
          isLockScreen: true,
        );

        // Update last used timestamp
        final updatedWallpaper = selectedWallpaper.copyWith(
          lastUsed: DateTime.now(),
        );
        await databaseService.updateWallpaper(updatedWallpaper);

        // Show notification for successful background rotation if enabled
        if (settings.enableNotifications) {
          await notificationService.showWallpaperUpdateNotification(
            wallpaper: selectedWallpaper,
            updateType: 'Both',
            isFromBackground: true,
          );
        }

        await persistentLogger.backgroundWallpaperAttempt(
          isPrivateMode: settings.privateModeEnabled,
          wallpaperType: settings.wallpaperRotationType.toString(),
          success: true,
          wallpaperPath: selectedWallpaper.path,
          duration: DateTime.now().difference(startTime).inMilliseconds,
        );

        developer.log(
          'Background wallpaper rotation completed: ${selectedWallpaper.name}',
          name: 'WallpaperBackgroundTask',
        );

        // Background tasks run at 15+ minute intervals only (no short-interval workarounds)
        await persistentLogger.info(
          'Background rotation completed, next run in ${inputData?['actual_interval_minutes'] ?? 15} minutes',
          category: 'BackgroundScheduling',
          metadata: {
            'wallpaper_name': selectedWallpaper.name,
            'next_run_minutes': inputData?['actual_interval_minutes'] ?? 15,
            'was_enforced': inputData?['enforced_minimum'] ?? false,
          },
        );

        await persistentLogger.backgroundTaskCompleted(
          task,
          true,
          duration: DateTime.now().difference(startTime).inMilliseconds,
        );

        return Future.value(true);
      } catch (wallpaperError) {
        await persistentLogger.backgroundWallpaperAttempt(
          isPrivateMode: settings.privateModeEnabled,
          wallpaperType: settings.wallpaperRotationType.toString(),
          success: false,
          wallpaperPath: selectedWallpaper.path,
          error: wallpaperError.toString(),
          duration: DateTime.now().difference(startTime).inMilliseconds,
        );

        // Show error notification for failed background rotation if enabled
        if (settings.enableNotifications) {
          await notificationService.showBackgroundRotationNotification(
            status: 'Failed to rotate wallpaper',
            details: 'Error: ${wallpaperError.toString()}',
            isError: true,
          );
        }

        developer.log(
          'Error setting wallpaper in background: $wallpaperError',
          name: 'WallpaperBackgroundTask',
          error: wallpaperError,
        );

        await persistentLogger.backgroundTaskCompleted(
          task,
          false,
          error: wallpaperError.toString(),
          duration: DateTime.now().difference(startTime).inMilliseconds,
        );

        return Future.value(false);
      }
    } catch (e) {
      await persistentLogger.backgroundTaskCompleted(
        task,
        false,
        error: e.toString(),
        duration: DateTime.now().difference(startTime).inMilliseconds,
      );

      // Show error notification for background task failure
      final notificationService = NotificationService();
      await notificationService.initialize();

      // Check if notifications are enabled
      final settingsService = SettingsService();
      final settings = await settingsService.getSettings();
      if (settings.enableNotifications) {
        await notificationService.showBackgroundRotationNotification(
          status: 'Background task failed',
          details: 'Error: ${e.toString()}',
          isError: true,
        );
      }

      developer.log(
        'Error in background task: $e',
        name: 'WallpaperBackgroundTask',
        error: e,
      );
      return Future.value(false);
    }
  });
}
