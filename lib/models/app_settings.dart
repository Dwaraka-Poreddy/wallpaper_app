import 'package:equatable/equatable.dart';

enum WallpaperRotationType {
  publicOnly,
  privateOnly,
  mixed,
}

class AppSettings extends Equatable {
  final bool autoRefreshEnabled;
  final int refreshIntervalSeconds;
  final WallpaperRotationType wallpaperRotationType;
  final bool privateModeEnabled;
  final bool biometricAuthEnabled;
  final String wallpaperDirectory;
  final bool downloadOnWifiOnly;
  final int maxCacheSize; // in MB
  final bool logEnabled;
  final bool enableNotifications;

  const AppSettings({
    this.autoRefreshEnabled = false,
    this.refreshIntervalSeconds = 1800, // 30 minutes in seconds
    this.wallpaperRotationType = WallpaperRotationType.publicOnly,
    this.privateModeEnabled = true, // Enable private mode protection by default
    this.biometricAuthEnabled = true,
    this.wallpaperDirectory = '',
    this.downloadOnWifiOnly = true,
    this.maxCacheSize = 500,
    this.logEnabled = true,
    this.enableNotifications = true,
  });

  AppSettings copyWith({
    bool? autoRefreshEnabled,
    int? refreshIntervalSeconds,
    WallpaperRotationType? wallpaperRotationType,
    bool? privateModeEnabled,
    bool? biometricAuthEnabled,
    String? wallpaperDirectory,
    bool? downloadOnWifiOnly,
    int? maxCacheSize,
    bool? logEnabled,
    bool? enableNotifications,
  }) {
    return AppSettings(
      autoRefreshEnabled: autoRefreshEnabled ?? this.autoRefreshEnabled,
      refreshIntervalSeconds:
          refreshIntervalSeconds ?? this.refreshIntervalSeconds,
      wallpaperRotationType:
          wallpaperRotationType ?? this.wallpaperRotationType,
      privateModeEnabled: privateModeEnabled ?? this.privateModeEnabled,
      biometricAuthEnabled: biometricAuthEnabled ?? this.biometricAuthEnabled,
      wallpaperDirectory: wallpaperDirectory ?? this.wallpaperDirectory,
      downloadOnWifiOnly: downloadOnWifiOnly ?? this.downloadOnWifiOnly,
      maxCacheSize: maxCacheSize ?? this.maxCacheSize,
      logEnabled: logEnabled ?? this.logEnabled,
      enableNotifications: enableNotifications ?? this.enableNotifications,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'autoRefreshEnabled': autoRefreshEnabled,
      'refreshIntervalSeconds': refreshIntervalSeconds,
      'wallpaperRotationType': wallpaperRotationType.name,
      'privateModeEnabled': privateModeEnabled,
      'biometricAuthEnabled': biometricAuthEnabled,
      'wallpaperDirectory': wallpaperDirectory,
      'downloadOnWifiOnly': downloadOnWifiOnly,
      'maxCacheSize': maxCacheSize,
      'logEnabled': logEnabled,
      'enableNotifications': enableNotifications,
    };
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      autoRefreshEnabled: json['autoRefreshEnabled'] ?? false,
      refreshIntervalSeconds: json['refreshIntervalSeconds'] ?? 1800,
      wallpaperRotationType:
          _parseWallpaperRotationType(json['wallpaperRotationType']),
      privateModeEnabled: json['privateModeEnabled'] ?? false,
      biometricAuthEnabled: json['biometricAuthEnabled'] ?? true,
      wallpaperDirectory: json['wallpaperDirectory'] ?? '',
      downloadOnWifiOnly: json['downloadOnWifiOnly'] ?? true,
      maxCacheSize: json['maxCacheSize'] ?? 500,
      logEnabled: json['logEnabled'] ?? true,
      enableNotifications: json['enableNotifications'] ?? true,
    );
  }

  static WallpaperRotationType _parseWallpaperRotationType(dynamic value) {
    if (value == null) {
      return WallpaperRotationType.publicOnly;
    }
    switch (value.toString()) {
      case 'publicOnly':
        return WallpaperRotationType.publicOnly;
      case 'privateOnly':
        return WallpaperRotationType.privateOnly;
      case 'mixed':
        return WallpaperRotationType.mixed;
      default:
        return WallpaperRotationType.publicOnly;
    }
  }

  // Helper methods for interval conversion and display
  String get intervalDisplayText {
    if (refreshIntervalSeconds < 60) {
      return '$refreshIntervalSeconds sec';
    } else if (refreshIntervalSeconds < 3600) {
      final minutes = refreshIntervalSeconds / 60;
      if (minutes == minutes.floor()) {
        return '${minutes.toInt()} min';
      } else {
        return '${minutes.toStringAsFixed(1)} min';
      }
    } else {
      final hours = refreshIntervalSeconds / 3600;
      if (hours == hours.floor()) {
        return '${hours.toInt()} hour${hours > 1 ? 's' : ''}';
      } else {
        return '${hours.toStringAsFixed(1)} hour${hours > 1 ? 's' : ''}';
      }
    }
  }

  // Check if private wallpapers should be included in rotation
  bool get shouldIncludePrivateWallpapers {
    return wallpaperRotationType == WallpaperRotationType.privateOnly ||
        wallpaperRotationType == WallpaperRotationType.mixed;
  }

  // Check if public wallpapers should be included in rotation
  bool get shouldIncludePublicWallpapers {
    return wallpaperRotationType == WallpaperRotationType.publicOnly ||
        wallpaperRotationType == WallpaperRotationType.mixed;
  }

  @override
  List<Object?> get props => [
        autoRefreshEnabled,
        refreshIntervalSeconds,
        wallpaperRotationType,
        privateModeEnabled,
        biometricAuthEnabled,
        wallpaperDirectory,
        downloadOnWifiOnly,
        maxCacheSize,
        logEnabled,
        enableNotifications,
      ];
}
