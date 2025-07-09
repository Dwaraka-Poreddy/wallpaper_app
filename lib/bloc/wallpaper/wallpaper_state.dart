import 'package:equatable/equatable.dart';
import '../../models/wallpaper.dart';

abstract class WallpaperState extends Equatable {
  const WallpaperState();

  @override
  List<Object?> get props => [];
}

class WallpaperInitial extends WallpaperState {}

class WallpaperLoading extends WallpaperState {}

class WallpaperLoaded extends WallpaperState {
  final List<Wallpaper> wallpapers;
  final List<Wallpaper> publicWallpapers;
  final List<Wallpaper> privateWallpapers;

  const WallpaperLoaded({
    required this.wallpapers,
    required this.publicWallpapers,
    required this.privateWallpapers,
  });

  @override
  List<Object?> get props => [wallpapers, publicWallpapers, privateWallpapers];
}

class WallpaperError extends WallpaperState {
  final String message;
  final String? details;

  const WallpaperError({
    required this.message,
    this.details,
  });

  @override
  List<Object?> get props => [message, details];
}

class WallpaperOperationInProgress extends WallpaperState {
  final String operation;
  final double? progress;

  const WallpaperOperationInProgress({
    required this.operation,
    this.progress,
  });

  @override
  List<Object?> get props => [operation, progress];
}

class WallpaperOperationSuccess extends WallpaperState {
  final String message;
  final List<Wallpaper> wallpapers;
  final List<Wallpaper> publicWallpapers;
  final List<Wallpaper> privateWallpapers;

  const WallpaperOperationSuccess({
    required this.message,
    required this.wallpapers,
    required this.publicWallpapers,
    required this.privateWallpapers,
  });

  @override
  List<Object?> get props =>
      [message, wallpapers, publicWallpapers, privateWallpapers];
}
