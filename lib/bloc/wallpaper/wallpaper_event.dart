import 'package:equatable/equatable.dart';
import '../../models/wallpaper.dart';

abstract class WallpaperEvent extends Equatable {
  const WallpaperEvent();

  @override
  List<Object?> get props => [];
}

class LoadWallpapers extends WallpaperEvent {
  final WallpaperType? type;

  const LoadWallpapers({this.type});

  @override
  List<Object?> get props => [type];
}

class AddWallpaperFromGallery extends WallpaperEvent {
  final String imagePath;
  final String name;
  final WallpaperType type;
  final List<String> tags;

  const AddWallpaperFromGallery({
    required this.imagePath,
    required this.name,
    required this.type,
    this.tags = const [],
  });

  @override
  List<Object?> get props => [imagePath, name, type, tags];
}

class AddWallpaperFromUrl extends WallpaperEvent {
  final String url;
  final String name;
  final WallpaperType type;
  final List<String> tags;

  const AddWallpaperFromUrl({
    required this.url,
    required this.name,
    required this.type,
    this.tags = const [],
  });

  @override
  List<Object?> get props => [url, name, type, tags];
}

class DeleteWallpaper extends WallpaperEvent {
  final String wallpaperId;

  const DeleteWallpaper(this.wallpaperId);

  @override
  List<Object?> get props => [wallpaperId];
}

class ToggleWallpaperFavorite extends WallpaperEvent {
  final String wallpaperId;

  const ToggleWallpaperFavorite(this.wallpaperId);

  @override
  List<Object?> get props => [wallpaperId];
}

class SetWallpaper extends WallpaperEvent {
  final String wallpaperId;
  final bool isLockScreen;

  const SetWallpaper({
    required this.wallpaperId,
    this.isLockScreen = false,
  });

  @override
  List<Object?> get props => [wallpaperId, isLockScreen];
}

class SetBothWallpapers extends WallpaperEvent {
  final String wallpaperId;

  const SetBothWallpapers(this.wallpaperId);

  @override
  List<Object?> get props => [wallpaperId];
}

class SetRandomWallpaper extends WallpaperEvent {
  final WallpaperType type;
  final bool isLockScreen;

  const SetRandomWallpaper({
    required this.type,
    this.isLockScreen = false,
  });

  @override
  List<Object?> get props => [type, isLockScreen];
}

class SetRandomBothWallpapers extends WallpaperEvent {
  final WallpaperType type;

  const SetRandomBothWallpapers(this.type);

  @override
  List<Object?> get props => [type];
}

class UpdateWallpaperTags extends WallpaperEvent {
  final String wallpaperId;
  final List<String> tags;

  const UpdateWallpaperTags({
    required this.wallpaperId,
    required this.tags,
  });

  @override
  List<Object?> get props => [wallpaperId, tags];
}

class UpdateWallpaperType extends WallpaperEvent {
  final String wallpaperId;
  final WallpaperType type;

  const UpdateWallpaperType({
    required this.wallpaperId,
    required this.type,
  });

  @override
  List<Object?> get props => [wallpaperId, type];
}
