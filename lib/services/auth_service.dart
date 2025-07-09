import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'logging_service.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  final LocalAuthentication _localAuth = LocalAuthentication();
  final LoggingService _logger = LoggingService();

  factory AuthService() => _instance;

  AuthService._internal();

  Future<bool> isBiometricAvailable() async {
    try {
      final isAvailable = await _localAuth.canCheckBiometrics;
      final isDeviceSupported = await _localAuth.isDeviceSupported();

      await _logger.debug(
        'Biometric availability: $isAvailable, Device supported: $isDeviceSupported',
        category: LoggingService.categoryAuth,
      );

      return isAvailable && isDeviceSupported;
    } catch (e) {
      await _logger.error(
        'Error checking biometric availability: $e',
        category: LoggingService.categoryAuth,
        stackTrace: e.toString(),
      );
      return false;
    }
  }

  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      final availableBiometrics = await _localAuth.getAvailableBiometrics();

      await _logger.debug(
        'Available biometrics: $availableBiometrics',
        category: LoggingService.categoryAuth,
      );

      return availableBiometrics;
    } catch (e) {
      await _logger.error(
        'Error getting available biometrics: $e',
        category: LoggingService.categoryAuth,
        stackTrace: e.toString(),
      );
      return [];
    }
  }

  Future<bool> authenticate({
    String reason = 'Please authenticate to access private wallpapers',
  }) async {
    try {
      await _logger.info(
        'Starting biometric authentication',
        category: LoggingService.categoryAuth,
      );

      final isAuthenticated = await _localAuth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
        ),
      );

      if (isAuthenticated) {
        await _logger.info(
          'Authentication successful',
          category: LoggingService.categoryAuth,
        );
      } else {
        await _logger.warning(
          'Authentication failed or cancelled',
          category: LoggingService.categoryAuth,
        );
      }

      return isAuthenticated;
    } catch (e) {
      await _logger.error(
        'Authentication error: $e',
        category: LoggingService.categoryAuth,
        stackTrace: e.toString(),
      );
      return false;
    }
  }

  Future<bool> isBiometricEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool('biometric_enabled') ?? true;
    } catch (e) {
      await _logger.error(
        'Error checking biometric enabled status: $e',
        category: LoggingService.categoryAuth,
      );
      return true; // Default to enabled
    }
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('biometric_enabled', enabled);

      await _logger.info(
        'Biometric authentication ${enabled ? 'enabled' : 'disabled'}',
        category: LoggingService.categoryAuth,
      );
    } catch (e) {
      await _logger.error(
        'Error setting biometric enabled status: $e',
        category: LoggingService.categoryAuth,
        stackTrace: e.toString(),
      );
    }
  }

  Future<bool> isPrivateModeEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool('private_mode_enabled') ?? false;
    } catch (e) {
      await _logger.error(
        'Error checking private mode status: $e',
        category: LoggingService.categoryAuth,
      );
      return false;
    }
  }

  Future<void> setPrivateModeEnabled(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('private_mode_enabled', enabled);

      await _logger.info(
        'Private mode ${enabled ? 'enabled' : 'disabled'}',
        category: LoggingService.categoryAuth,
      );
    } catch (e) {
      await _logger.error(
        'Error setting private mode status: $e',
        category: LoggingService.categoryAuth,
        stackTrace: e.toString(),
      );
    }
  }

  Future<bool> authenticateForPrivateMode() async {
    try {
      final privateModeEnabled = await isPrivateModeEnabled();
      final biometricAuthEnabled = await isBiometricEnabled();

      if (!privateModeEnabled) {
        return true; // No authentication needed if private mode is disabled
      }

      if (!biometricAuthEnabled) {
        return true; // No authentication needed if biometric is disabled
      }

      final biometricAvailable = await isBiometricAvailable();
      if (!biometricAvailable) {
        await _logger.warning(
          'Biometric authentication not available, allowing access',
          category: LoggingService.categoryAuth,
        );
        return true; // Allow access if biometric is not available
      }

      return await authenticate(
        reason: 'Please authenticate to access private wallpapers',
      );
    } catch (e) {
      await _logger.error(
        'Error in private mode authentication: $e',
        category: LoggingService.categoryAuth,
        stackTrace: e.toString(),
      );
      return false;
    }
  }
}
