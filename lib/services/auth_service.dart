import 'package:flutter/services.dart';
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

      // Check if biometric authentication is available first
      final isAvailable = await isBiometricAvailable();
      if (!isAvailable) {
        await _logger.warning(
          'Biometric authentication not available on this device',
          category: LoggingService.categoryAuth,
        );
        // Still try authentication as it might fall back to PIN/password
      }

      final availableBiometrics = await getAvailableBiometrics();
      await _logger.info(
        'Available biometrics: $availableBiometrics',
        category: LoggingService.categoryAuth,
      );

      final isAuthenticated = await _localAuth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: false, // Allow PIN/password fallback
          stickyAuth: true,
          useErrorDialogs: true,
        ),
      );

      if (isAuthenticated) {
        await _logger.info(
          'Authentication successful',
          category: LoggingService.categoryAuth,
        );
      } else {
        await _logger.warning(
          'Authentication failed or cancelled by user',
          category: LoggingService.categoryAuth,
        );
      }

      return isAuthenticated;
    } on PlatformException catch (e) {
      await _logger.error(
        'Platform exception during authentication: ${e.code} - ${e.message}',
        category: LoggingService.categoryAuth,
        stackTrace: e.toString(),
      );

      // Handle specific platform exceptions
      if (e.code == 'no_fragment_activity') {
        await _logger.warning(
          'Fragment activity error - attempting retry with different options',
          category: LoggingService.categoryAuth,
        );
        // Try again after a delay with different options
        await Future.delayed(const Duration(milliseconds: 500));
        try {
          final isAuthenticated = await _localAuth.authenticate(
            localizedReason: reason,
            options: const AuthenticationOptions(
              biometricOnly: false,
              stickyAuth: false, // Try without sticky auth
              useErrorDialogs: true,
            ),
          );
          return isAuthenticated;
        } catch (retryError) {
          await _logger.error(
            'Retry authentication failed: $retryError',
            category: LoggingService.categoryAuth,
            stackTrace: retryError.toString(),
          );
          return false;
        }
      }

      return false;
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
      return prefs.getBool('private_mode_enabled') ??
          true; // Default to enabled for security
    } catch (e) {
      await _logger.error(
        'Error checking private mode status: $e',
        category: LoggingService.categoryAuth,
      );
      return true; // Default to enabled for security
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

      await _logger.info(
        'Private mode check: privateModeEnabled=$privateModeEnabled, biometricAuthEnabled=$biometricAuthEnabled',
        category: LoggingService.categoryAuth,
      );

      // If private mode is completely disabled, no authentication needed
      if (!privateModeEnabled) {
        await _logger.info(
          'Private mode disabled, allowing access',
          category: LoggingService.categoryAuth,
        );
        return true;
      }

      // If biometric auth is disabled but private mode is enabled,
      // we should still protect private content (this is a security decision)
      if (!biometricAuthEnabled) {
        await _logger.warning(
          'Biometric auth disabled but private mode enabled - requiring authentication anyway',
          category: LoggingService.categoryAuth,
        );
        // Still require authentication even if biometric is disabled
      }

      final biometricAvailable = await isBiometricAvailable();
      if (!biometricAvailable) {
        await _logger.warning(
          'Biometric authentication not available on device',
          category: LoggingService.categoryAuth,
        );
        // Still try to authenticate - it might fall back to PIN/password
      }

      // Always try to authenticate for private mode
      final result = await authenticate(
        reason: 'Please authenticate to access private wallpapers',
      );

      await _logger.info(
        'Authentication result: $result',
        category: LoggingService.categoryAuth,
      );

      return result;
    } catch (e) {
      await _logger.error(
        'Error in private mode authentication: $e',
        category: LoggingService.categoryAuth,
        stackTrace: e.toString(),
      );
      return false;
    }
  }

  /// Reset all authentication settings - useful for testing
  Future<void> resetAuthenticationSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('private_mode_enabled');
      await prefs.remove('biometric_enabled');

      await _logger.info(
        'Authentication settings reset to defaults',
        category: LoggingService.categoryAuth,
      );
    } catch (e) {
      await _logger.error(
        'Error resetting authentication settings: $e',
        category: LoggingService.categoryAuth,
        stackTrace: e.toString(),
      );
    }
  }
}
