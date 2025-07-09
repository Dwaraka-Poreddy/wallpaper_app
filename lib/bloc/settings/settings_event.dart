import 'package:equatable/equatable.dart';

abstract class SettingsEvent extends Equatable {
  const SettingsEvent();

  @override
  List<Object?> get props => [];
}

class LoadSettings extends SettingsEvent {}

class UpdateAutoRefresh extends SettingsEvent {
  final bool enabled;
  final int intervalMinutes;

  const UpdateAutoRefresh({
    required this.enabled,
    required this.intervalMinutes,
  });

  @override
  List<Object?> get props => [enabled, intervalMinutes];
}

class UpdatePrivateMode extends SettingsEvent {
  final bool enabled;

  const UpdatePrivateMode(this.enabled);

  @override
  List<Object?> get props => [enabled];
}

class UpdateBiometricAuth extends SettingsEvent {
  final bool enabled;

  const UpdateBiometricAuth(this.enabled);

  @override
  List<Object?> get props => [enabled];
}

class UpdateWifiOnlyDownload extends SettingsEvent {
  final bool enabled;

  const UpdateWifiOnlyDownload(this.enabled);

  @override
  List<Object?> get props => [enabled];
}

class UpdateMaxCacheSize extends SettingsEvent {
  final int sizeMB;

  const UpdateMaxCacheSize(this.sizeMB);

  @override
  List<Object?> get props => [sizeMB];
}

class UpdateLogging extends SettingsEvent {
  final bool enabled;

  const UpdateLogging(this.enabled);

  @override
  List<Object?> get props => [enabled];
}

class UpdateNotifications extends SettingsEvent {
  final bool enabled;

  const UpdateNotifications(this.enabled);

  @override
  List<Object?> get props => [enabled];
}

class ResetSettings extends SettingsEvent {}
