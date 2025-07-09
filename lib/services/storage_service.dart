import 'dart:io';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:uuid/uuid.dart';
import '../models/wallpaper.dart';
import 'logging_service.dart';

class StorageService {
  static final StorageService _instance = StorageService._internal();
  final Dio _dio = Dio();
  final LoggingService _logger = LoggingService();
  final Uuid _uuid = const Uuid();

  factory StorageService() => _instance;

  StorageService._internal() {
    _setupDio();
  }

  void _setupDio() {
    _dio.options.connectTimeout = const Duration(seconds: 30);
    _dio.options.receiveTimeout = const Duration(seconds: 30);
    _dio.interceptors.add(LogInterceptor(
      requestBody: false,
      responseBody: false,
      logPrint: (obj) => _logger.debug(obj.toString(),
          category: LoggingService.categoryNetwork),
    ));
  }

  Future<Directory> get _wallpaperDirectory async {
    final appDir = await getApplicationDocumentsDirectory();
    final wallpaperDir = Directory(path.join(appDir.path, 'wallpapers'));
    if (!await wallpaperDir.exists()) {
      await wallpaperDir.create(recursive: true);
    }
    return wallpaperDir;
  }

  Future<Directory> get _publicWallpaperDirectory async {
    final wallpaperDir = await _wallpaperDirectory;
    final publicDir = Directory(path.join(wallpaperDir.path, 'public'));
    if (!await publicDir.exists()) {
      await publicDir.create(recursive: true);
    }
    return publicDir;
  }

  Future<Directory> get _privateWallpaperDirectory async {
    final wallpaperDir = await _wallpaperDirectory;
    final privateDir = Directory(path.join(wallpaperDir.path, 'private'));
    if (!await privateDir.exists()) {
      await privateDir.create(recursive: true);
    }
    return privateDir;
  }

  Future<String> saveImageFromGallery(
    String sourcePath,
    String name,
    WallpaperType type,
  ) async {
    try {
      final sourceFile = File(sourcePath);
      if (!await sourceFile.exists()) {
        await _logger.error(
          'Source file does not exist at path: $sourcePath',
          category: LoggingService.categoryStorage,
        );
        throw Exception('Source file does not exist at path: $sourcePath');
      }

      // Check if file is readable
      try {
        await sourceFile.readAsBytes();
      } catch (e) {
        await _logger.error(
          'Source file is not readable: $e',
          category: LoggingService.categoryStorage,
        );
        throw Exception(
            'Cannot read the selected image. It might be protected or inaccessible.');
      }

      final targetDir = type == WallpaperType.public
          ? await _publicWallpaperDirectory
          : await _privateWallpaperDirectory;

      // Ensure target directory exists and is writable
      if (!await targetDir.exists()) {
        await targetDir.create(recursive: true);
      }

      // Generate a unique file name
      final extension = path.extension(sourcePath).isEmpty
          ? '.jpg'
          : path.extension(sourcePath);
      final fileName = '${_uuid.v4()}$extension';
      final targetPath = path.join(targetDir.path, fileName);

      // Copy the file with better error handling
      try {
        await sourceFile.copy(targetPath);
      } catch (e) {
        await _logger.error(
          'Failed to copy file: $e',
          category: LoggingService.categoryStorage,
          stackTrace: e.toString(),
        );
        throw Exception('Failed to save image. Please try again.');
      }

      // Verify the new file exists
      final newFile = File(targetPath);
      if (!await newFile.exists()) {
        throw Exception('File was copied but cannot be found at destination.');
      }

      await _logger.info(
        'Image saved from gallery: $name',
        category: LoggingService.categoryStorage,
        metadata: {'type': type.name, 'path': targetPath},
      );

      return targetPath;
    } catch (e) {
      await _logger.error(
        'Failed to save image from gallery: $e',
        category: LoggingService.categoryStorage,
        stackTrace: e.toString(),
      );
      rethrow;
    }
  }

  Future<String> downloadAndSaveImage(
    String url,
    String name,
    WallpaperType type, {
    Function(int, int)? onProgress,
  }) async {
    try {
      await _logger.info(
        'Starting download: $url',
        category: LoggingService.categoryNetwork,
      );

      final targetDir = type == WallpaperType.public
          ? await _publicWallpaperDirectory
          : await _privateWallpaperDirectory;

      final extension = _getExtensionFromUrl(url);
      final fileName = '${_uuid.v4()}$extension';
      final targetPath = path.join(targetDir.path, fileName);

      final response = await _dio.get(
        url,
        options: Options(responseType: ResponseType.bytes),
        onReceiveProgress: onProgress,
      );

      final file = File(targetPath);
      await file.writeAsBytes(response.data);

      await _logger.info(
        'Image downloaded and saved: $name',
        category: LoggingService.categoryNetwork,
        metadata: {
          'url': url,
          'type': type.name,
          'path': targetPath,
          'size': response.data.length,
        },
      );

      return targetPath;
    } catch (e) {
      await _logger.error(
        'Failed to download image: $e',
        category: LoggingService.categoryNetwork,
        stackTrace: e.toString(),
        metadata: {'url': url},
      );
      rethrow;
    }
  }

  Future<void> deleteImage(String imagePath) async {
    try {
      final file = File(imagePath);
      if (await file.exists()) {
        await file.delete();
        await _logger.info(
          'Image deleted: $imagePath',
          category: LoggingService.categoryStorage,
        );
      }
    } catch (e) {
      await _logger.error(
        'Failed to delete image: $e',
        category: LoggingService.categoryStorage,
        stackTrace: e.toString(),
        metadata: {'path': imagePath},
      );
      rethrow;
    }
  }

  Future<bool> imageExists(String imagePath) async {
    try {
      return await File(imagePath).exists();
    } catch (e) {
      await _logger.error(
        'Error checking if image exists: $e',
        category: LoggingService.categoryStorage,
        metadata: {'path': imagePath},
      );
      return false;
    }
  }

  Future<int> getImageSize(String imagePath) async {
    try {
      final file = File(imagePath);
      if (await file.exists()) {
        return await file.length();
      }
      return 0;
    } catch (e) {
      await _logger.error(
        'Error getting image size: $e',
        category: LoggingService.categoryStorage,
        metadata: {'path': imagePath},
      );
      return 0;
    }
  }

  Future<int> getTotalCacheSize() async {
    try {
      final wallpaperDir = await _wallpaperDirectory;
      int totalSize = 0;

      await for (final entity in wallpaperDir.list(recursive: true)) {
        if (entity is File) {
          totalSize += await entity.length();
        }
      }

      return totalSize;
    } catch (e) {
      await _logger.error(
        'Error calculating cache size: $e',
        category: LoggingService.categoryStorage,
      );
      return 0;
    }
  }

  Future<void> clearCache({WallpaperType? type}) async {
    try {
      if (type != null) {
        final dir = type == WallpaperType.public
            ? await _publicWallpaperDirectory
            : await _privateWallpaperDirectory;

        if (await dir.exists()) {
          await dir.delete(recursive: true);
          await dir.create();
        }
      } else {
        final wallpaperDir = await _wallpaperDirectory;
        if (await wallpaperDir.exists()) {
          await wallpaperDir.delete(recursive: true);
          await wallpaperDir.create();
        }
      }

      await _logger.info(
        'Cache cleared',
        category: LoggingService.categoryStorage,
        metadata: {'type': type?.name ?? 'all'},
      );
    } catch (e) {
      await _logger.error(
        'Error clearing cache: $e',
        category: LoggingService.categoryStorage,
        stackTrace: e.toString(),
      );
      rethrow;
    }
  }

  String _getExtensionFromUrl(String url) {
    final uri = Uri.parse(url);
    final pathExtension = path.extension(uri.path);

    if (pathExtension.isNotEmpty) {
      return pathExtension;
    }

    // Default to .jpg if no extension found
    return '.jpg';
  }

  Future<Uint8List?> getImageBytes(String imagePath) async {
    try {
      final file = File(imagePath);
      if (await file.exists()) {
        return await file.readAsBytes();
      }
      return null;
    } catch (e) {
      await _logger.error(
        'Error reading image bytes: $e',
        category: LoggingService.categoryStorage,
        metadata: {'path': imagePath},
      );
      return null;
    }
  }
}
