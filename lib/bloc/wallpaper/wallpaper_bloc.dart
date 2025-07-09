import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import '../../models/wallpaper.dart';
import '../../services/database_service.dart';
import '../../services/storage_service.dart';
import '../../services/wallpaper_service.dart';
import '../../services/permission_service.dart';
import '../../services/logging_service.dart';
import 'wallpaper_event.dart';
import 'wallpaper_state.dart';

class WallpaperBloc extends Bloc<WallpaperEvent, WallpaperState> {
  final DatabaseService _databaseService;
  final StorageService _storageService;
  final WallpaperService _wallpaperService;
  final PermissionService _permissionService;
  final LoggingService _logger;
  final Uuid _uuid = const Uuid();

  WallpaperBloc({
    DatabaseService? databaseService,
    StorageService? storageService,
    WallpaperService? wallpaperService,
    PermissionService? permissionService,
    LoggingService? logger,
  })  : _databaseService = databaseService ?? DatabaseService(),
        _storageService = storageService ?? StorageService(),
        _wallpaperService = wallpaperService ?? WallpaperService(),
        _permissionService = permissionService ?? PermissionService(),
        _logger = logger ?? LoggingService(),
        super(WallpaperInitial()) {
    on<LoadWallpapers>(_onLoadWallpapers);
    on<AddWallpaperFromGallery>(_onAddWallpaperFromGallery);
    on<AddWallpaperFromUrl>(_onAddWallpaperFromUrl);
    on<DeleteWallpaper>(_onDeleteWallpaper);
    on<ToggleWallpaperFavorite>(_onToggleWallpaperFavorite);
    on<SetWallpaper>(_onSetWallpaper);
    on<SetBothWallpapers>(_onSetBothWallpapers);
    on<SetRandomWallpaper>(_onSetRandomWallpaper);
    on<SetRandomBothWallpapers>(_onSetRandomBothWallpapers);
    on<UpdateWallpaperTags>(_onUpdateWallpaperTags);
    on<UpdateWallpaperType>(_onUpdateWallpaperType);
  }

  Future<void> _onLoadWallpapers(
    LoadWallpapers event,
    Emitter<WallpaperState> emit,
  ) async {
    try {
      emit(WallpaperLoading());

      List<Wallpaper> allWallpapers;
      try {
        allWallpapers = await _databaseService.getAllWallpapers();
      } catch (e) {
        await _logger.error(
          'Failed to load wallpapers from database: $e',
          category: LoggingService.categoryWallpaper,
          stackTrace: e.toString(),
        );
        emit(WallpaperError(
          message: 'Failed to load wallpapers',
          details: 'Database error: ${e.toString()}',
        ));
        return;
      }

      if (allWallpapers.isEmpty) {
        emit(const WallpaperLoaded(
          wallpapers: [],
          publicWallpapers: [],
          privateWallpapers: [],
        ));
        return;
      }

      // Use try-catch for filtering in case there's a type issue
      List<Wallpaper> publicWallpapers = [];
      List<Wallpaper> privateWallpapers = [];

      try {
        publicWallpapers =
            allWallpapers.where((w) => w.type == WallpaperType.public).toList();
        privateWallpapers = allWallpapers
            .where((w) => w.type == WallpaperType.private)
            .toList();
      } catch (e) {
        await _logger.error(
          'Error filtering wallpapers: $e',
          category: LoggingService.categoryWallpaper,
          stackTrace: e.toString(),
        );
        // Continue with empty lists rather than crashing
      }

      emit(WallpaperLoaded(
        wallpapers: allWallpapers,
        publicWallpapers: publicWallpapers,
        privateWallpapers: privateWallpapers,
      ));

      await _logger.info(
        'Wallpapers loaded: ${allWallpapers.length} total, ${publicWallpapers.length} public, ${privateWallpapers.length} private',
        category: LoggingService.categoryWallpaper,
      );
    } catch (e) {
      await _logger.error(
        'Error loading wallpapers: $e',
        category: LoggingService.categoryWallpaper,
        stackTrace: e.toString(),
      );
      emit(WallpaperError(
          message: 'Failed to load wallpapers', details: e.toString()));
    }
  }

  Future<void> _onAddWallpaperFromGallery(
    AddWallpaperFromGallery event,
    Emitter<WallpaperState> emit,
  ) async {
    try {
      emit(const WallpaperOperationInProgress(
          operation: 'Checking permissions'));

      // Validate input
      if (event.imagePath.isEmpty) {
        emit(const WallpaperError(
          message: 'Invalid image path',
          details: 'The selected image path is empty or invalid',
        ));
        return;
      }

      // Check permissions first
      final hasPermission = await _permissionService.requestStoragePermission();
      if (!hasPermission) {
        emit(const WallpaperError(
          message: 'Storage permission required',
          details:
              'Please grant storage permission to add wallpapers from gallery',
        ));
        return;
      }

      emit(const WallpaperOperationInProgress(
          operation: 'Adding wallpaper from gallery'));

      // Check if file exists before trying to save
      final sourceFile = File(event.imagePath);
      if (!await sourceFile.exists()) {
        emit(WallpaperError(
          message: 'File not found',
          details:
              'The selected image file could not be found: ${event.imagePath}',
        ));
        return;
      }

      // Try to save the image
      String savedPath;
      try {
        savedPath = await _storageService.saveImageFromGallery(
          event.imagePath,
          event.name,
          event.type,
        );
      } catch (e) {
        emit(WallpaperError(
          message: 'Failed to save image',
          details: e.toString(),
        ));
        return;
      }

      // Create and insert the wallpaper
      final wallpaper = Wallpaper(
        id: _uuid.v4(),
        name: event.name,
        path: savedPath,
        type: event.type,
        source: WallpaperSource.gallery,
        createdAt: DateTime.now(),
        tags: event.tags,
      );

      try {
        await _databaseService.insertWallpaper(wallpaper);
      } catch (e) {
        emit(WallpaperError(
          message: 'Failed to add wallpaper to database',
          details: e.toString(),
        ));
        return;
      }

      await _logger.info(
        'Wallpaper added from gallery: ${event.name}',
        category: LoggingService.categoryWallpaper,
        metadata: {
          'type': event.type.name,
          'source': 'gallery',
        },
      );

      // Reload wallpapers to show updated list
      add(const LoadWallpapers());
    } catch (e) {
      await _logger.error(
        'Error adding wallpaper from gallery: $e',
        category: LoggingService.categoryWallpaper,
        stackTrace: e.toString(),
      );
      emit(WallpaperError(
          message: 'Failed to add wallpaper from gallery',
          details: e.toString()));
    }
  }

  Future<void> _onAddWallpaperFromUrl(
    AddWallpaperFromUrl event,
    Emitter<WallpaperState> emit,
  ) async {
    try {
      emit(const WallpaperOperationInProgress(
          operation: 'Checking permissions'));

      // Check permissions first
      final hasPermission = await _permissionService.requestStoragePermission();
      if (!hasPermission) {
        emit(const WallpaperError(
          message: 'Storage permission required',
          details: 'Please grant storage permission to download wallpapers',
        ));
        return;
      }

      emit(const WallpaperOperationInProgress(
          operation: 'Downloading wallpaper'));

      final savedPath = await _storageService.downloadAndSaveImage(
        event.url,
        event.name,
        event.type,
        onProgress: (received, total) {
          final progress = total > 0 ? received / total : 0.0;
          emit(WallpaperOperationInProgress(
            operation: 'Downloading wallpaper',
            progress: progress,
          ));
        },
      );

      final wallpaper = Wallpaper(
        id: _uuid.v4(),
        name: event.name,
        path: savedPath,
        type: event.type,
        source: WallpaperSource.network,
        createdAt: DateTime.now(),
        originalUrl: event.url,
        tags: event.tags,
      );

      await _databaseService.insertWallpaper(wallpaper);

      await _logger.info(
        'Wallpaper downloaded and added: ${event.name}',
        category: LoggingService.categoryWallpaper,
        metadata: {
          'type': event.type.name,
          'source': 'network',
          'url': event.url,
        },
      );

      // Reload wallpapers to show updated list
      add(const LoadWallpapers());
    } catch (e) {
      await _logger.error(
        'Error downloading wallpaper: $e',
        category: LoggingService.categoryWallpaper,
        stackTrace: e.toString(),
      );
      emit(WallpaperError(
          message: 'Failed to download wallpaper', details: e.toString()));
    }
  }

  Future<void> _onDeleteWallpaper(
    DeleteWallpaper event,
    Emitter<WallpaperState> emit,
  ) async {
    try {
      emit(const WallpaperOperationInProgress(operation: 'Deleting wallpaper'));

      final wallpapers = await _databaseService.getAllWallpapers();
      final wallpaper =
          wallpapers.where((w) => w.id == event.wallpaperId).firstOrNull;

      if (wallpaper != null) {
        // Delete physical file
        await _storageService.deleteImage(wallpaper.path);

        // Delete from database
        await _databaseService.deleteWallpaper(event.wallpaperId);

        await _logger.info(
          'Wallpaper deleted: ${wallpaper.name}',
          category: LoggingService.categoryWallpaper,
        );

        // Reload wallpapers
        add(const LoadWallpapers());
      } else {
        emit(const WallpaperError(message: 'Wallpaper not found'));
      }
    } catch (e) {
      await _logger.error(
        'Error deleting wallpaper: $e',
        category: LoggingService.categoryWallpaper,
        stackTrace: e.toString(),
      );
      emit(WallpaperError(
          message: 'Failed to delete wallpaper', details: e.toString()));
    }
  }

  Future<void> _onToggleWallpaperFavorite(
    ToggleWallpaperFavorite event,
    Emitter<WallpaperState> emit,
  ) async {
    try {
      final wallpapers = await _databaseService.getAllWallpapers();
      final wallpaper =
          wallpapers.where((w) => w.id == event.wallpaperId).firstOrNull;

      if (wallpaper != null) {
        final updatedWallpaper = wallpaper.copyWith(
          isFavorite: !wallpaper.isFavorite,
        );

        await _databaseService.updateWallpaper(updatedWallpaper);

        await _logger.info(
          'Wallpaper favorite toggled: ${wallpaper.name} - ${updatedWallpaper.isFavorite ? 'favorited' : 'unfavorited'}',
          category: LoggingService.categoryWallpaper,
        );

        // Reload wallpapers
        add(const LoadWallpapers());
      }
    } catch (e) {
      await _logger.error(
        'Error toggling wallpaper favorite: $e',
        category: LoggingService.categoryWallpaper,
        stackTrace: e.toString(),
      );
      emit(WallpaperError(
          message: 'Failed to update favorite status', details: e.toString()));
    }
  }

  Future<void> _onSetWallpaper(
    SetWallpaper event,
    Emitter<WallpaperState> emit,
  ) async {
    try {
      emit(const WallpaperOperationInProgress(operation: 'Setting wallpaper'));

      final wallpaperSet = await _wallpaperService.setWallpaperById(
        event.wallpaperId,
        isLockScreen: event.isLockScreen,
      );

      if (wallpaperSet != null) {
        // Keep current wallpapers visible and update lastUsed locally
        final currentState = state;
        if (currentState is WallpaperLoaded) {
          // Update the wallpaper's lastUsed timestamp locally
          final updatedWallpapers = currentState.wallpapers.map((w) {
            if (w.id == event.wallpaperId) {
              return w.copyWith(lastUsed: DateTime.now());
            }
            return w;
          }).toList();

          final updatedPublicWallpapers = updatedWallpapers
              .where((w) => w.type == WallpaperType.public)
              .toList();
          final updatedPrivateWallpapers = updatedWallpapers
              .where((w) => w.type == WallpaperType.private)
              .toList();

          emit(WallpaperOperationSuccess(
            message: 'Wallpaper set successfully',
            wallpapers: updatedWallpapers,
            publicWallpapers: updatedPublicWallpapers,
            privateWallpapers: updatedPrivateWallpapers,
          ));

          // No need to refresh wallpapers anymore - we updated locally!
        } else {
          // If we don't have a loaded state, just emit success and load
          emit(const WallpaperOperationSuccess(
            message: 'Wallpaper set successfully',
            wallpapers: [],
            publicWallpapers: [],
            privateWallpapers: [],
          ));
          add(const LoadWallpapers());
        }

        await _logger.info(
          'Wallpaper set successfully',
          category: LoggingService.categoryWallpaper,
        );
      } else {
        emit(const WallpaperError(message: 'Failed to set wallpaper'));
      }
    } catch (e) {
      await _logger.error(
        'Error setting wallpaper: $e',
        category: LoggingService.categoryWallpaper,
        stackTrace: e.toString(),
      );
      emit(WallpaperError(
          message: 'Failed to set wallpaper', details: e.toString()));
    }
  }

  Future<void> _onSetBothWallpapers(
    SetBothWallpapers event,
    Emitter<WallpaperState> emit,
  ) async {
    try {
      emit(const WallpaperOperationInProgress(
          operation: 'Setting wallpaper for both screens'));

      final wallpaperSet =
          await _wallpaperService.setBothWallpapersById(event.wallpaperId);

      if (wallpaperSet != null) {
        // Keep current wallpapers visible and update lastUsed locally
        final currentState = state;
        if (currentState is WallpaperLoaded) {
          // Update the wallpaper's lastUsed timestamp locally
          final updatedWallpapers = currentState.wallpapers.map((w) {
            if (w.id == event.wallpaperId) {
              return w.copyWith(lastUsed: DateTime.now());
            }
            return w;
          }).toList();

          final updatedPublicWallpapers = updatedWallpapers
              .where((w) => w.type == WallpaperType.public)
              .toList();
          final updatedPrivateWallpapers = updatedWallpapers
              .where((w) => w.type == WallpaperType.private)
              .toList();

          emit(WallpaperOperationSuccess(
            message: 'Wallpaper set for both screens successfully',
            wallpapers: updatedWallpapers,
            publicWallpapers: updatedPublicWallpapers,
            privateWallpapers: updatedPrivateWallpapers,
          ));
        } else {
          add(const LoadWallpapers());
        }

        await _logger.info(
          'Wallpaper set for both screens successfully',
          category: LoggingService.categoryWallpaper,
        );
      } else {
        emit(const WallpaperError(message: 'Failed to set wallpaper'));
      }
    } catch (e) {
      await _logger.error(
        'Error setting both wallpapers: $e',
        category: LoggingService.categoryWallpaper,
        stackTrace: e.toString(),
      );
      emit(WallpaperError(
          message: 'Failed to set wallpaper', details: e.toString()));
    }
  }

  Future<void> _onSetRandomWallpaper(
    SetRandomWallpaper event,
    Emitter<WallpaperState> emit,
  ) async {
    try {
      emit(const WallpaperOperationInProgress(
          operation: 'Setting random wallpaper'));

      final wallpaperSet = await _wallpaperService.setRandomWallpaper(
        event.type,
        isLockScreen: event.isLockScreen,
      );
      if (wallpaperSet != null) {
        // Keep current wallpapers visible and update lastUsed locally
        final currentState = state;
        if (currentState is WallpaperLoaded) {
          // Update the wallpaper's lastUsed timestamp locally
          final updatedWallpapers = currentState.wallpapers.map((w) {
            if (w.id == wallpaperSet.id) {
              return w.copyWith(lastUsed: DateTime.now());
            }
            return w;
          }).toList();

          final updatedPublicWallpapers = updatedWallpapers
              .where((w) => w.type == WallpaperType.public)
              .toList();
          final updatedPrivateWallpapers = updatedWallpapers
              .where((w) => w.type == WallpaperType.private)
              .toList();

          emit(WallpaperOperationSuccess(
            message: 'Random wallpaper set successfully',
            wallpapers: updatedWallpapers,
            publicWallpapers: updatedPublicWallpapers,
            privateWallpapers: updatedPrivateWallpapers,
          ));
        } else {
          add(const LoadWallpapers());
        }

        await _logger.info(
          'Random wallpaper set successfully',
          category: LoggingService.categoryWallpaper,
        );
      } else {
        emit(const WallpaperError(
            message: 'No wallpapers available for random selection'));
      }
    } catch (e) {
      await _logger.error(
        'Error setting random wallpaper: $e',
        category: LoggingService.categoryWallpaper,
        stackTrace: e.toString(),
      );
      emit(WallpaperError(
          message: 'Failed to set random wallpaper', details: e.toString()));
    }
  }

  Future<void> _onSetRandomBothWallpapers(
    SetRandomBothWallpapers event,
    Emitter<WallpaperState> emit,
  ) async {
    try {
      emit(const WallpaperOperationInProgress(
          operation: 'Setting random wallpaper for both screens'));

      final wallpaperSet =
          await _wallpaperService.setRandomBothWallpapers(event.type);
      if (wallpaperSet != null) {
        // Keep current wallpapers visible and update lastUsed locally
        final currentState = state;
        if (currentState is WallpaperLoaded) {
          // Update the wallpaper's lastUsed timestamp locally
          final updatedWallpapers = currentState.wallpapers.map((w) {
            if (w.id == wallpaperSet.id) {
              return w.copyWith(lastUsed: DateTime.now());
            }
            return w;
          }).toList();

          final updatedPublicWallpapers = updatedWallpapers
              .where((w) => w.type == WallpaperType.public)
              .toList();
          final updatedPrivateWallpapers = updatedWallpapers
              .where((w) => w.type == WallpaperType.private)
              .toList();

          emit(WallpaperOperationSuccess(
            message: 'Random wallpaper set for both screens successfully',
            wallpapers: updatedWallpapers,
            publicWallpapers: updatedPublicWallpapers,
            privateWallpapers: updatedPrivateWallpapers,
          ));
        } else {
          add(const LoadWallpapers());
        }

        await _logger.info(
          'Random wallpaper set for both screens successfully',
          category: LoggingService.categoryWallpaper,
        );
      } else {
        emit(const WallpaperError(
            message: 'No wallpapers available for random selection'));
      }
    } catch (e) {
      await _logger.error(
        'Error setting random wallpaper for both screens: $e',
        category: LoggingService.categoryWallpaper,
        stackTrace: e.toString(),
      );
      emit(WallpaperError(
          message: 'Failed to set random wallpaper', details: e.toString()));
    }
  }

  Future<void> _onUpdateWallpaperTags(
    UpdateWallpaperTags event,
    Emitter<WallpaperState> emit,
  ) async {
    try {
      final wallpapers = await _databaseService.getAllWallpapers();
      final wallpaper =
          wallpapers.where((w) => w.id == event.wallpaperId).firstOrNull;

      if (wallpaper != null) {
        final updatedWallpaper = wallpaper.copyWith(tags: event.tags);
        await _databaseService.updateWallpaper(updatedWallpaper);

        await _logger.info(
          'Wallpaper tags updated: ${wallpaper.name}',
          category: LoggingService.categoryWallpaper,
          metadata: {'tags': event.tags},
        );

        // Reload wallpapers
        add(const LoadWallpapers());
      }
    } catch (e) {
      await _logger.error(
        'Error updating wallpaper tags: $e',
        category: LoggingService.categoryWallpaper,
        stackTrace: e.toString(),
      );
      emit(WallpaperError(
          message: 'Failed to update tags', details: e.toString()));
    }
  }

  Future<void> _onUpdateWallpaperType(
    UpdateWallpaperType event,
    Emitter<WallpaperState> emit,
  ) async {
    try {
      final wallpapers = await _databaseService.getAllWallpapers();
      final wallpaper =
          wallpapers.where((w) => w.id == event.wallpaperId).firstOrNull;

      if (wallpaper != null) {
        final updatedWallpaper = wallpaper.copyWith(type: event.type);
        await _databaseService.updateWallpaper(updatedWallpaper);

        await _logger.info(
          'Wallpaper type updated: ${wallpaper.name} -> ${event.type.name}',
          category: LoggingService.categoryWallpaper,
          metadata: {
            'old_type': wallpaper.type.name,
            'new_type': event.type.name
          },
        );

        // Reload wallpapers to get updated lists
        final updatedWallpapers = await _databaseService.getAllWallpapers();
        final publicWallpapers = updatedWallpapers
            .where((w) => w.type == WallpaperType.public)
            .toList();
        final privateWallpapers = updatedWallpapers
            .where((w) => w.type == WallpaperType.private)
            .toList();

        // Show success message first
        emit(WallpaperOperationSuccess(
          message: 'Wallpaper moved to ${event.type.name} collection',
          wallpapers: updatedWallpapers,
          publicWallpapers: publicWallpapers,
          privateWallpapers: privateWallpapers,
        ));

        // Then emit loaded state to keep the UI in sync
        await Future.delayed(const Duration(milliseconds: 500));
        emit(WallpaperLoaded(
          wallpapers: updatedWallpapers,
          publicWallpapers: publicWallpapers,
          privateWallpapers: privateWallpapers,
        ));
      }
    } catch (e) {
      await _logger.error(
        'Error updating wallpaper type: $e',
        category: LoggingService.categoryWallpaper,
        stackTrace: e.toString(),
      );
      emit(WallpaperError(
          message: 'Failed to update wallpaper type', details: e.toString()));
    }
  }
}
