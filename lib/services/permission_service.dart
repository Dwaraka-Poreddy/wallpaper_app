import 'package:permission_handler/permission_handler.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'logging_service.dart';

class PermissionService {
  static final PermissionService _instance = PermissionService._internal();
  final LoggingService _logger = LoggingService();

  factory PermissionService() => _instance;

  PermissionService._internal();

  Future<bool> requestStoragePermission() async {
    try {
      await _logger.info(
        'Requesting storage permission',
        category: LoggingService.categoryPermissions,
      );

      List<Permission> permissions = [];

      // For Android 13+ (API 33+), use Permission.photos
      // For older Android, use Permission.storage
      final androidInfo = await DeviceInfoPlugin().androidInfo;
      final sdkInt = androidInfo.version.sdkInt;

      if (sdkInt >= 33) {
        if (await Permission.photos.isDenied ||
            await Permission.photos.isPermanentlyDenied) {
          permissions.add(Permission.photos);
        }
      } else {
        if (await Permission.storage.isDenied ||
            await Permission.storage.isPermanentlyDenied) {
          permissions.add(Permission.storage);
        }
      }

      if (permissions.isEmpty) {
        await _logger.info(
          'Storage permissions already granted',
          category: LoggingService.categoryPermissions,
        );
        return true;
      }

      final statuses = await permissions.request();
      bool allGranted = true;

      for (final entry in statuses.entries) {
        final permission = entry.key;
        final status = entry.value;

        if ((permission == Permission.photos &&
                (status.isGranted || status.isLimited)) ||
            (permission == Permission.storage && status.isGranted)) {
          continue;
        } else if (!status.isGranted) {
          allGranted = false;
          if (status.isPermanentlyDenied) {
            await _logger.warning(
              'Permission ${permission.toString()} permanently denied',
              category: LoggingService.categoryPermissions,
            );
            await openAppSettings();
          } else {
            await _logger.warning(
              'Permission ${permission.toString()} denied',
              category: LoggingService.categoryPermissions,
            );
          }
        }
      }

      if (allGranted) {
        await _logger.info(
          'Storage permissions granted',
          category: LoggingService.categoryPermissions,
        );
      }

      return allGranted;
    } catch (e) {
      await _logger.error(
        'Error requesting storage permission: $e',
        category: LoggingService.categoryPermissions,
        stackTrace: e.toString(),
      );
      return false;
    }
  }

  Future<bool> requestPhotosPermission() async {
    try {
      await _logger.info(
        'Requesting photos permission',
        category: LoggingService.categoryPermissions,
      );

      final status = await Permission.photos.request();

      if (status.isGranted || status.isLimited) {
        await _logger.info(
          'Photos permission granted',
          category: LoggingService.categoryPermissions,
        );
        return true;
      } else if (status.isDenied) {
        await _logger.warning(
          'Photos permission denied',
          category: LoggingService.categoryPermissions,
        );
        return false;
      } else if (status.isPermanentlyDenied) {
        await _logger.warning(
          'Photos permission permanently denied',
          category: LoggingService.categoryPermissions,
        );
        await openAppSettings();
        return false;
      }

      return false;
    } catch (e) {
      await _logger.error(
        'Error requesting photos permission: $e',
        category: LoggingService.categoryPermissions,
        stackTrace: e.toString(),
      );
      return false;
    }
  }

  Future<bool> requestNotificationPermission() async {
    try {
      await _logger.info(
        'Requesting notification permission',
        category: LoggingService.categoryPermissions,
      );

      final status = await Permission.notification.request();

      if (status.isGranted) {
        await _logger.info(
          'Notification permission granted',
          category: LoggingService.categoryPermissions,
        );
        return true;
      } else {
        await _logger.warning(
          'Notification permission denied',
          category: LoggingService.categoryPermissions,
        );
        return false;
      }
    } catch (e) {
      await _logger.error(
        'Error requesting notification permission: $e',
        category: LoggingService.categoryPermissions,
        stackTrace: e.toString(),
      );
      return false;
    }
  }

  Future<bool> hasStoragePermission() async {
    try {
      final status = await Permission.storage.status;
      return status.isGranted;
    } catch (e) {
      await _logger.error(
        'Error checking storage permission: $e',
        category: LoggingService.categoryPermissions,
      );
      return false;
    }
  }

  Future<bool> hasPhotosPermission() async {
    try {
      final status = await Permission.photos.status;
      return status.isGranted || status.isLimited;
    } catch (e) {
      await _logger.error(
        'Error checking photos permission: $e',
        category: LoggingService.categoryPermissions,
      );
      return false;
    }
  }

  Future<bool> hasNotificationPermission() async {
    try {
      final status = await Permission.notification.status;
      return status.isGranted;
    } catch (e) {
      await _logger.error(
        'Error checking notification permission: $e',
        category: LoggingService.categoryPermissions,
      );
      return false;
    }
  }

  Future<bool> requestAllPermissions() async {
    try {
      await _logger.info(
        'Requesting all required permissions',
        category: LoggingService.categoryPermissions,
      );

      final androidInfo = await DeviceInfoPlugin().androidInfo;
      final sdkInt = androidInfo.version.sdkInt;
      final permissions = <Permission>[];
      if (sdkInt >= 33) {
        permissions.add(Permission.photos);
      } else {
        permissions.add(Permission.storage);
      }
      permissions.add(Permission.notification);

      final statuses = await permissions.request();

      bool allGranted = true;
      for (final entry in statuses.entries) {
        final permission = entry.key;
        final status = entry.value;

        if ((permission == Permission.photos &&
                (status.isGranted || status.isLimited)) ||
            (permission == Permission.storage && status.isGranted) ||
            (permission == Permission.notification && status.isGranted)) {
          continue;
        } else {
          allGranted = false;
          await _logger.warning(
            'Permission ${permission.toString()} not granted: ${status.toString()}',
            category: LoggingService.categoryPermissions,
          );

          if (status.isPermanentlyDenied) {
            await _logger.warning(
              'Permission ${permission.toString()} permanently denied, opening app settings',
              category: LoggingService.categoryPermissions,
            );
            await openAppSettings();
          }
        }
      }

      if (allGranted) {
        await _logger.info(
          'All permissions granted',
          category: LoggingService.categoryPermissions,
        );
      } else {
        await _logger.warning(
          'Some permissions were not granted',
          category: LoggingService.categoryPermissions,
        );
      }

      return allGranted;
    } catch (e) {
      await _logger.error(
        'Error requesting all permissions: $e',
        category: LoggingService.categoryPermissions,
        stackTrace: e.toString(),
      );
      return false;
    }
  }

  Future<Map<Permission, PermissionStatus>> checkAllPermissions() async {
    try {
      final androidInfo = await DeviceInfoPlugin().androidInfo;
      final sdkInt = androidInfo.version.sdkInt;
      final permissions = <Permission>[];
      if (sdkInt >= 33) {
        permissions.add(Permission.photos);
      } else {
        permissions.add(Permission.storage);
      }
      permissions.add(Permission.notification);

      final statuses = <Permission, PermissionStatus>{};
      for (final permission in permissions) {
        statuses[permission] = await permission.status;
      }

      return statuses;
    } catch (e) {
      await _logger.error(
        'Error checking all permissions: $e',
        category: LoggingService.categoryPermissions,
        stackTrace: e.toString(),
      );
      return {};
    }
  }
}
