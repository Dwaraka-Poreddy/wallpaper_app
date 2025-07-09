import 'package:equatable/equatable.dart';

class AppSettings extends Equatable {
  final bool autoRefreshEnabled;
  final int refreshIntervalMinutes;
  final bool privateModeEnabled;
  final bool biometricAuthEnabled;
  final String wallpaperDirectory;
  final bool downloadOnWifiOnly;
  final int maxCacheSize; // in MB
  final bool logEnabled;
  final bool enableNotifications;

  const AppSettings({
    this.autoRefreshEnabled = false,
    this.refreshIntervalMinutes = 30,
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
    int? refreshIntervalMinutes,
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
      refreshIntervalMinutes:
          refreshIntervalMinutes ?? this.refreshIntervalMinutes,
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
      'refreshIntervalMinutes': refreshIntervalMinutes,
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
      refreshIntervalMinutes: json['refreshIntervalMinutes'] ?? 30,
      privateModeEnabled: json['privateModeEnabled'] ?? false,
      biometricAuthEnabled: json['biometricAuthEnabled'] ?? true,
      wallpaperDirectory: json['wallpaperDirectory'] ?? '',
      downloadOnWifiOnly: json['downloadOnWifiOnly'] ?? true,
      maxCacheSize: json['maxCacheSize'] ?? 500,
      logEnabled: json['logEnabled'] ?? true,
      enableNotifications: json['enableNotifications'] ?? true,
    );
  }

  @override
  List<Object?> get props => [
        autoRefreshEnabled,
        refreshIntervalMinutes,
        privateModeEnabled,
        biometricAuthEnabled,
        wallpaperDirectory,
        downloadOnWifiOnly,
        maxCacheSize,
        logEnabled,
        enableNotifications,
      ];
}
