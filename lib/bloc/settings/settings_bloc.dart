import 'package:flutter_bloc/flutter_bloc.dart';
import '../../services/settings_service.dart';
import '../../services/background_service.dart';
import '../../services/logging_service.dart';
import 'settings_event.dart';
import 'settings_state.dart';

class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  final SettingsService _settingsService;
  final BackgroundService _backgroundService;
  final LoggingService _logger;

  SettingsBloc({
    SettingsService? settingsService,
    BackgroundService? backgroundService,
    LoggingService? logger,
  })  : _settingsService = settingsService ?? SettingsService(),
        _backgroundService = backgroundService ?? BackgroundService(),
        _logger = logger ?? LoggingService(),
        super(SettingsInitial()) {
    on<LoadSettings>(_onLoadSettings);
    on<UpdateAutoRefresh>(_onUpdateAutoRefresh);
    on<UpdateWallpaperRotationType>(_onUpdateWallpaperRotationType);
    on<UpdatePrivateMode>(_onUpdatePrivateMode);
    on<UpdateBiometricAuth>(_onUpdateBiometricAuth);
    on<UpdateWifiOnlyDownload>(_onUpdateWifiOnlyDownload);
    on<UpdateMaxCacheSize>(_onUpdateMaxCacheSize);
    on<UpdateLogging>(_onUpdateLogging);
    on<UpdateNotifications>(_onUpdateNotifications);
    on<ResetSettings>(_onResetSettings);
  }

  Future<void> _onLoadSettings(
    LoadSettings event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      emit(SettingsLoading());
      final settings = await _settingsService.getSettings();
      emit(SettingsLoaded(settings));

      await _logger.info(
        'Settings loaded successfully',
        category: LoggingService.categoryGeneral,
      );
    } catch (e) {
      await _logger.error(
        'Error loading settings: $e',
        category: LoggingService.categoryGeneral,
        stackTrace: e.toString(),
      );
      emit(SettingsError(
          message: 'Failed to load settings', details: e.toString()));
    }
  }

  Future<void> _onUpdateAutoRefresh(
    UpdateAutoRefresh event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      await _settingsService.updateAutoRefresh(
          event.enabled, event.intervalSeconds);

      // Update background service
      if (event.enabled) {
        await _backgroundService.scheduleWallpaperRefresh();
      } else {
        await _backgroundService.cancelWallpaperRefresh();
      }

      final settings = await _settingsService.getSettings();
      emit(SettingsUpdateSuccess(
        settings: settings,
        message: 'Auto refresh settings updated',
      ));

      await _logger.info(
        'Auto refresh updated: enabled=${event.enabled}, interval=${event.intervalSeconds}sec',
        category: LoggingService.categoryGeneral,
      );
    } catch (e) {
      await _logger.error(
        'Error updating auto refresh: $e',
        category: LoggingService.categoryGeneral,
        stackTrace: e.toString(),
      );
      emit(SettingsError(
          message: 'Failed to update auto refresh', details: e.toString()));
    }
  }

  Future<void> _onUpdateWallpaperRotationType(
    UpdateWallpaperRotationType event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      await _settingsService.updateWallpaperRotationType(event.type);

      // Update background service with new settings
      final settings = await _settingsService.getSettings();
      if (settings.autoRefreshEnabled) {
        await _backgroundService.scheduleWallpaperRefresh();
      }

      emit(SettingsUpdateSuccess(
        settings: settings,
        message: 'Wallpaper rotation type updated',
      ));

      await _logger.info(
        'Wallpaper rotation type updated: ${event.type.name}',
        category: LoggingService.categoryGeneral,
      );
    } catch (e) {
      await _logger.error(
        'Error updating wallpaper rotation type: $e',
        category: LoggingService.categoryGeneral,
        stackTrace: e.toString(),
      );
      emit(SettingsError(
          message: 'Failed to update rotation setting', details: e.toString()));
    }
  }

  Future<void> _onUpdatePrivateMode(
    UpdatePrivateMode event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      await _settingsService.updatePrivateMode(event.enabled);
      final settings = await _settingsService.getSettings();
      emit(SettingsUpdateSuccess(
        settings: settings,
        message: 'Private mode ${event.enabled ? 'enabled' : 'disabled'}',
      ));

      await _logger.info(
        'Private mode updated: ${event.enabled}',
        category: LoggingService.categoryGeneral,
      );
    } catch (e) {
      await _logger.error(
        'Error updating private mode: $e',
        category: LoggingService.categoryGeneral,
        stackTrace: e.toString(),
      );
      emit(SettingsError(
          message: 'Failed to update private mode', details: e.toString()));
    }
  }

  Future<void> _onUpdateBiometricAuth(
    UpdateBiometricAuth event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      await _settingsService.updateBiometricAuth(event.enabled);
      final settings = await _settingsService.getSettings();
      emit(SettingsUpdateSuccess(
        settings: settings,
        message:
            'Biometric authentication ${event.enabled ? 'enabled' : 'disabled'}',
      ));

      await _logger.info(
        'Biometric auth updated: ${event.enabled}',
        category: LoggingService.categoryGeneral,
      );
    } catch (e) {
      await _logger.error(
        'Error updating biometric auth: $e',
        category: LoggingService.categoryGeneral,
        stackTrace: e.toString(),
      );
      emit(SettingsError(
          message: 'Failed to update biometric auth', details: e.toString()));
    }
  }

  Future<void> _onUpdateWifiOnlyDownload(
    UpdateWifiOnlyDownload event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      await _settingsService.updateWifiOnlyDownload(event.enabled);
      final settings = await _settingsService.getSettings();
      emit(SettingsUpdateSuccess(
        settings: settings,
        message: 'WiFi only download ${event.enabled ? 'enabled' : 'disabled'}',
      ));

      await _logger.info(
        'WiFi only download updated: ${event.enabled}',
        category: LoggingService.categoryGeneral,
      );
    } catch (e) {
      await _logger.error(
        'Error updating WiFi only download: $e',
        category: LoggingService.categoryGeneral,
        stackTrace: e.toString(),
      );
      emit(SettingsError(
          message: 'Failed to update WiFi only download',
          details: e.toString()));
    }
  }

  Future<void> _onUpdateMaxCacheSize(
    UpdateMaxCacheSize event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      await _settingsService.updateMaxCacheSize(event.sizeMB);
      final settings = await _settingsService.getSettings();
      emit(SettingsUpdateSuccess(
        settings: settings,
        message: 'Cache size limit updated to ${event.sizeMB}MB',
      ));

      await _logger.info(
        'Max cache size updated: ${event.sizeMB}MB',
        category: LoggingService.categoryGeneral,
      );
    } catch (e) {
      await _logger.error(
        'Error updating max cache size: $e',
        category: LoggingService.categoryGeneral,
        stackTrace: e.toString(),
      );
      emit(SettingsError(
          message: 'Failed to update cache size', details: e.toString()));
    }
  }

  Future<void> _onUpdateLogging(
    UpdateLogging event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      await _settingsService.updateLogging(event.enabled);
      final settings = await _settingsService.getSettings();
      emit(SettingsUpdateSuccess(
        settings: settings,
        message: 'Logging ${event.enabled ? 'enabled' : 'disabled'}',
      ));

      await _logger.info(
        'Logging updated: ${event.enabled}',
        category: LoggingService.categoryGeneral,
      );
    } catch (e) {
      await _logger.error(
        'Error updating logging: $e',
        category: LoggingService.categoryGeneral,
        stackTrace: e.toString(),
      );
      emit(SettingsError(
          message: 'Failed to update logging', details: e.toString()));
    }
  }

  Future<void> _onUpdateNotifications(
    UpdateNotifications event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      await _settingsService.updateNotifications(event.enabled);
      final settings = await _settingsService.getSettings();
      emit(SettingsUpdateSuccess(
        settings: settings,
        message: 'Notifications ${event.enabled ? 'enabled' : 'disabled'}',
      ));

      await _logger.info(
        'Notifications updated: ${event.enabled}',
        category: LoggingService.categoryGeneral,
      );
    } catch (e) {
      await _logger.error(
        'Error updating notifications: $e',
        category: LoggingService.categoryGeneral,
        stackTrace: e.toString(),
      );
      emit(SettingsError(
          message: 'Failed to update notifications', details: e.toString()));
    }
  }

  Future<void> _onResetSettings(
    ResetSettings event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      await _settingsService.resetToDefaults();

      // Cancel background service when resetting
      await _backgroundService.cancelWallpaperRefresh();

      final settings = await _settingsService.getSettings();
      emit(SettingsUpdateSuccess(
        settings: settings,
        message: 'Settings reset to defaults',
      ));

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
      emit(SettingsError(
          message: 'Failed to reset settings', details: e.toString()));
    }
  }
}
