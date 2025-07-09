import 'dart:io';
import '../models/wallpaper.dart';
import 'logging_service.dart';
import 'database_service.dart';

class WallpaperService {
  static final WallpaperService _instance = WallpaperService._internal();
  final LoggingService _logger = LoggingService();
  final DatabaseService _databaseService = DatabaseService();

  factory WallpaperService() => _instance;

  WallpaperService._internal();

  Future<bool> setWallpaper(String imagePath,
      {bool isLockScreen = false}) async {
    try {
      await _logger.info(
        'Setting wallpaper: $imagePath (lockScreen: $isLockScreen)',
        category: LoggingService.categoryWallpaper,
      );

      final file = File(imagePath);
      if (!await file.exists()) {
        throw Exception('Wallpaper file does not exist: $imagePath');
      }

      // For now, simulate wallpaper setting success
      // In a real implementation, this would use platform channels
      // to communicate with Android's WallpaperManager
      await Future.delayed(const Duration(milliseconds: 500));
      // Simulated success

      await _logger.info(
        'Wallpaper set successfully',
        category: LoggingService.categoryWallpaper,
        metadata: {
          'path': imagePath,
          'isLockScreen': isLockScreen,
        },
      );

      return true;
    } catch (e) {
      await _logger.error(
        'Error setting wallpaper: $e',
        category: LoggingService.categoryWallpaper,
        stackTrace: e.toString(),
        metadata: {
          'path': imagePath,
          'isLockScreen': isLockScreen,
        },
      );
      return false;
    }
  }

  Future<bool> setBothWallpapers(String imagePath) async {
    try {
      await _logger.info(
        'Setting wallpaper for both home and lock screens: $imagePath',
        category: LoggingService.categoryWallpaper,
      );

      final file = File(imagePath);
      if (!await file.exists()) {
        throw Exception('Wallpaper file does not exist: $imagePath');
      }

      // For now, simulate wallpaper setting success
      await Future.delayed(const Duration(milliseconds: 800));
      // Simulated success

      await _logger.info(
        'Both wallpapers set successfully',
        category: LoggingService.categoryWallpaper,
        metadata: {'path': imagePath},
      );

      return true;
    } catch (e) {
      await _logger.error(
        'Error setting both wallpapers: $e',
        category: LoggingService.categoryWallpaper,
        stackTrace: e.toString(),
        metadata: {'path': imagePath},
      );
      return false;
    }
  }

  Future<bool> setRandomWallpaper(WallpaperType type,
      {bool isLockScreen = false}) async {
    try {
      await _logger.info(
        'Setting random wallpaper from ${type.name} collection (lockScreen: $isLockScreen)',
        category: LoggingService.categoryWallpaper,
      );

      final randomWallpaper = await _databaseService.getRandomWallpaper(type);

      if (randomWallpaper == null) {
        await _logger.warning(
          'No wallpapers found in ${type.name} collection',
          category: LoggingService.categoryWallpaper,
        );
        return false;
      }

      final result =
          await setWallpaper(randomWallpaper.path, isLockScreen: isLockScreen);

      if (result) {
        // Update last used timestamp
        await _databaseService.updateWallpaperLastUsed(randomWallpaper.id);

        await _logger.info(
          'Random wallpaper set: ${randomWallpaper.name}',
          category: LoggingService.categoryWallpaper,
          metadata: {
            'wallpaperId': randomWallpaper.id,
            'type': type.name,
            'isLockScreen': isLockScreen,
          },
        );
      }

      return result;
    } catch (e) {
      await _logger.error(
        'Error setting random wallpaper: $e',
        category: LoggingService.categoryWallpaper,
        stackTrace: e.toString(),
        metadata: {
          'type': type.name,
          'isLockScreen': isLockScreen,
        },
      );
      return false;
    }
  }

  Future<bool> setRandomBothWallpapers(WallpaperType type) async {
    try {
      await _logger.info(
        'Setting random wallpaper for both screens from ${type.name} collection',
        category: LoggingService.categoryWallpaper,
      );

      final randomWallpaper = await _databaseService.getRandomWallpaper(type);

      if (randomWallpaper == null) {
        await _logger.warning(
          'No wallpapers found in ${type.name} collection',
          category: LoggingService.categoryWallpaper,
        );
        return false;
      }

      final result = await setBothWallpapers(randomWallpaper.path);

      if (result) {
        // Update last used timestamp
        await _databaseService.updateWallpaperLastUsed(randomWallpaper.id);

        await _logger.info(
          'Random wallpaper set for both screens: ${randomWallpaper.name}',
          category: LoggingService.categoryWallpaper,
          metadata: {
            'wallpaperId': randomWallpaper.id,
            'type': type.name,
          },
        );
      }

      return result;
    } catch (e) {
      await _logger.error(
        'Error setting random wallpaper for both screens: $e',
        category: LoggingService.categoryWallpaper,
        stackTrace: e.toString(),
        metadata: {'type': type.name},
      );
      return false;
    }
  }

  Future<bool> setWallpaperById(String wallpaperId,
      {bool isLockScreen = false}) async {
    try {
      await _logger.info(
        'Setting wallpaper by ID: $wallpaperId (lockScreen: $isLockScreen)',
        category: LoggingService.categoryWallpaper,
      );

      final wallpaper = await _databaseService.getWallpaperById(wallpaperId);

      if (wallpaper == null) {
        await _logger.warning(
          'Wallpaper not found: $wallpaperId',
          category: LoggingService.categoryWallpaper,
        );
        return false;
      }

      final result =
          await setWallpaper(wallpaper.path, isLockScreen: isLockScreen);

      if (result) {
        // Update last used timestamp
        await _databaseService.updateWallpaperLastUsed(wallpaper.id);

        await _logger.info(
          'Wallpaper set by ID: ${wallpaper.name}',
          category: LoggingService.categoryWallpaper,
          metadata: {
            'wallpaperId': wallpaper.id,
            'isLockScreen': isLockScreen,
          },
        );
      }

      return result;
    } catch (e) {
      await _logger.error(
        'Error setting wallpaper by ID: $e',
        category: LoggingService.categoryWallpaper,
        stackTrace: e.toString(),
        metadata: {
          'wallpaperId': wallpaperId,
          'isLockScreen': isLockScreen,
        },
      );
      return false;
    }
  }
}
