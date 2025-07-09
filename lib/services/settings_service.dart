import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_settings.dart';
import 'logging_service.dart';

class SettingsService {
  static final SettingsService _instance = SettingsService._internal();
  final LoggingService _logger = LoggingService();

  static const String _settingsKey = 'app_settings';

  factory SettingsService() => _instance;

  SettingsService._internal();

  Future<AppSettings> getSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final settingsJson = prefs.getString(_settingsKey);

      if (settingsJson != null) {
        final settingsMap = jsonDecode(settingsJson);
        return AppSettings.fromJson(settingsMap);
      }

      // Return default settings if none exist
      return const AppSettings();
    } catch (e) {
      await _logger.error(
        'Error loading settings: $e',
        category: LoggingService.categoryGeneral,
        stackTrace: e.toString(),
      );
      return const AppSettings();
    }
  }

  Future<void> saveSettings(AppSettings settings) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final settingsJson = jsonEncode(settings.toJson());
      await prefs.setString(_settingsKey, settingsJson);

      await _logger.info(
        'Settings saved successfully',
        category: LoggingService.categoryGeneral,
        metadata: settings.toJson(),
      );
    } catch (e) {
      await _logger.error(
        'Error saving settings: $e',
        category: LoggingService.categoryGeneral,
        stackTrace: e.toString(),
      );
      rethrow;
    }
  }

  Future<void> updateAutoRefresh(bool enabled, int intervalSeconds) async {
    try {
      final currentSettings = await getSettings();
      final updatedSettings = currentSettings.copyWith(
        autoRefreshEnabled: enabled,
        refreshIntervalSeconds: intervalSeconds,
      );
      await saveSettings(updatedSettings);

      await _logger.info(
        'Auto refresh updated: enabled=$enabled, interval=${intervalSeconds}sec',
        category: LoggingService.categoryGeneral,
      );
    } catch (e) {
      await _logger.error(
        'Error updating auto refresh settings: $e',
        category: LoggingService.categoryGeneral,
        stackTrace: e.toString(),
      );
      rethrow;
    }
  }

  Future<void> updatePrivateMode(bool enabled) async {
    try {
      final currentSettings = await getSettings();
      final updatedSettings = currentSettings.copyWith(
        privateModeEnabled: enabled,
      );
      await saveSettings(updatedSettings);

      await _logger.info(
        'Private mode updated: $enabled',
        category: LoggingService.categoryGeneral,
      );
    } catch (e) {
      await _logger.error(
        'Error updating private mode: $e',
        category: LoggingService.categoryGeneral,
        stackTrace: e.toString(),
      );
      rethrow;
    }
  }

  Future<void> updateBiometricAuth(bool enabled) async {
    try {
      final currentSettings = await getSettings();
      final updatedSettings = currentSettings.copyWith(
        biometricAuthEnabled: enabled,
      );
      await saveSettings(updatedSettings);

      await _logger.info(
        'Biometric auth updated: $enabled',
        category: LoggingService.categoryGeneral,
      );
    } catch (e) {
      await _logger.error(
        'Error updating biometric auth: $e',
        category: LoggingService.categoryGeneral,
        stackTrace: e.toString(),
      );
      rethrow;
    }
  }

  Future<void> updateWifiOnlyDownload(bool enabled) async {
    try {
      final currentSettings = await getSettings();
      final updatedSettings = currentSettings.copyWith(
        downloadOnWifiOnly: enabled,
      );
      await saveSettings(updatedSettings);

      await _logger.info(
        'WiFi only download updated: $enabled',
        category: LoggingService.categoryGeneral,
      );
    } catch (e) {
      await _logger.error(
        'Error updating WiFi only download: $e',
        category: LoggingService.categoryGeneral,
        stackTrace: e.toString(),
      );
      rethrow;
    }
  }

  Future<void> updateMaxCacheSize(int sizeMB) async {
    try {
      final currentSettings = await getSettings();
      final updatedSettings = currentSettings.copyWith(
        maxCacheSize: sizeMB,
      );
      await saveSettings(updatedSettings);

      await _logger.info(
        'Max cache size updated: ${sizeMB}MB',
        category: LoggingService.categoryGeneral,
      );
    } catch (e) {
      await _logger.error(
        'Error updating max cache size: $e',
        category: LoggingService.categoryGeneral,
        stackTrace: e.toString(),
      );
      rethrow;
    }
  }

  Future<void> updateLogging(bool enabled) async {
    try {
      final currentSettings = await getSettings();
      final updatedSettings = currentSettings.copyWith(
        logEnabled: enabled,
      );
      await saveSettings(updatedSettings);

      await _logger.info(
        'Logging updated: $enabled',
        category: LoggingService.categoryGeneral,
      );
    } catch (e) {
      await _logger.error(
        'Error updating logging: $e',
        category: LoggingService.categoryGeneral,
        stackTrace: e.toString(),
      );
      rethrow;
    }
  }

  Future<void> updateNotifications(bool enabled) async {
    try {
      final currentSettings = await getSettings();
      final updatedSettings = currentSettings.copyWith(
        enableNotifications: enabled,
      );
      await saveSettings(updatedSettings);

      await _logger.info(
        'Notifications updated: $enabled',
        category: LoggingService.categoryGeneral,
      );
    } catch (e) {
      await _logger.error(
        'Error updating notifications: $e',
        category: LoggingService.categoryGeneral,
        stackTrace: e.toString(),
      );
      rethrow;
    }
  }

  Future<void> updateWallpaperRotationType(WallpaperRotationType type) async {
    try {
      final currentSettings = await getSettings();
      final updatedSettings = currentSettings.copyWith(
        wallpaperRotationType: type,
      );
      await saveSettings(updatedSettings);

      await _logger.info(
        'Wallpaper rotation type updated: ${type.name}',
        category: LoggingService.categoryGeneral,
      );
    } catch (e) {
      await _logger.error(
        'Error updating wallpaper rotation type: $e',
        category: LoggingService.categoryGeneral,
        stackTrace: e.toString(),
      );
      rethrow;
    }
  }

  Future<void> resetToDefaults() async {
    try {
      const defaultSettings = AppSettings();
      await saveSettings(defaultSettings);

      await _logger.info(
        'Settings reset to defaults',
        category: LoggingService.categoryGeneral,
      );
    } catch (e) {
      await _logger.error(
        'Error resetting settings: $e',
        category: LoggingService.categoryGeneral,
        stackTrace: e.toString(),
      );
      rethrow;
    }
  }
}
