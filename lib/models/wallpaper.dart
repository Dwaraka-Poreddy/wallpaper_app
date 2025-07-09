import 'package:equatable/equatable.dart';

enum WallpaperType { public, private }

enum WallpaperSource { gallery, network }

class Wallpaper extends Equatable {
  final String id;
  final String name;
  final String path;
  final WallpaperType type;
  final WallpaperSource source;
  final DateTime createdAt;
  final DateTime? lastUsed;
  final String? originalUrl;
  final bool isFavorite;
  final List<String> tags;

  const Wallpaper({
    required this.id,
    required this.name,
    required this.path,
    required this.type,
    required this.source,
    required this.createdAt,
    this.lastUsed,
    this.originalUrl,
    this.isFavorite = false,
    this.tags = const [],
  });

  Wallpaper copyWith({
    String? id,
    String? name,
    String? path,
    WallpaperType? type,
    WallpaperSource? source,
    DateTime? createdAt,
    DateTime? lastUsed,
    String? originalUrl,
    bool? isFavorite,
    List<String>? tags,
  }) {
    return Wallpaper(
      id: id ?? this.id,
      name: name ?? this.name,
      path: path ?? this.path,
      type: type ?? this.type,
      source: source ?? this.source,
      createdAt: createdAt ?? this.createdAt,
      lastUsed: lastUsed ?? this.lastUsed,
      originalUrl: originalUrl ?? this.originalUrl,
      isFavorite: isFavorite ?? this.isFavorite,
      tags: tags ?? this.tags,
    );
  }

  Map<String, dynamic> toJson() {
    String tagsString = tags.isNotEmpty ? tags.join(',') : '';

    return {
      'id': id,
      'name': name,
      'path': path,
      'type': type.index,
      'source': source.index,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'lastUsed': lastUsed?.millisecondsSinceEpoch,
      'originalUrl': originalUrl,
      'isFavorite': isFavorite ? 1 : 0,
      'tags': tagsString,
    };
  }

  factory Wallpaper.fromJson(Map<String, dynamic> json) {
    List<String> parseTags(dynamic tagsData) {
      if (tagsData == null) return [];
      if (tagsData is String) {
        if (tagsData.isEmpty) return [];
        return tagsData.split(',').where((tag) => tag.isNotEmpty).toList();
      }
      return [];
    }

    return Wallpaper(
      id: json['id'],
      name: json['name'],
      path: json['path'],
      type: WallpaperType.values[json['type']],
      source: WallpaperSource.values[json['source']],
      createdAt: DateTime.fromMillisecondsSinceEpoch(json['createdAt']),
      lastUsed: json['lastUsed'] != null
          ? DateTime.fromMillisecondsSinceEpoch(json['lastUsed'])
          : null,
      originalUrl: json['originalUrl'],
      isFavorite: json['isFavorite'] == 1,
      tags: parseTags(json['tags']),
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        path,
        type,
        source,
        createdAt,
        lastUsed,
        originalUrl,
        isFavorite,
        tags,
      ];
}
