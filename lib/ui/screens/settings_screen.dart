import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/settings/settings_bloc.dart';
import '../../bloc/settings/settings_event.dart';
import '../../bloc/settings/settings_state.dart';
import '../../models/app_settings.dart';
import '../../services/background_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              context.read<SettingsBloc>().add(LoadSettings());
            },
            tooltip: 'Refresh Settings',
          ),
        ],
      ),
      body: BlocConsumer<SettingsBloc, SettingsState>(
        listener: (context, state) {
          if (state is SettingsError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
            );
          } else if (state is SettingsUpdateSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Theme.of(context).colorScheme.primary,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is SettingsLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is SettingsError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 64,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Error loading settings',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(state.message),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      context.read<SettingsBloc>().add(LoadSettings());
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          AppSettings? settings;
          if (state is SettingsLoaded) {
            settings = state.settings;
          } else if (state is SettingsUpdateSuccess) {
            settings = state.settings;
          }

          if (settings == null) {
            return const Center(child: Text('No settings available'));
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildWallpaperSection(context, settings),
              const SizedBox(height: 24),
              _buildBackgroundTaskSection(context, settings),
              const SizedBox(height: 24),
              _buildSecuritySection(context, settings),
              const SizedBox(height: 24),
              _buildStorageSection(context, settings),
              const SizedBox(height: 24),
              _buildAppSection(context, settings),
              const SizedBox(height: 24),
              _buildActionsSection(context),
            ],
          );
        },
      ),
    );
  }

  Widget _buildWallpaperSection(BuildContext context, AppSettings settings) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Wallpaper Settings',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Auto Refresh'),
              subtitle: const Text('Automatically change wallpaper'),
              value: settings.autoRefreshEnabled,
              onChanged: (value) {
                context.read<SettingsBloc>().add(
                      UpdateAutoRefresh(
                        enabled: value,
                        intervalSeconds: settings.refreshIntervalSeconds,
                      ),
                    );
              },
            ),
            if (settings.autoRefreshEnabled) ...[
              const Divider(),
              ListTile(
                title: const Text('Refresh Interval'),
                subtitle: Text(settings.intervalDisplayText),
                trailing: DropdownButton<int>(
                  value: settings.refreshIntervalSeconds,
                  items: const [
                    DropdownMenuItem(value: 30, child: Text('30 sec')),
                    DropdownMenuItem(value: 60, child: Text('1 min')),
                    DropdownMenuItem(value: 300, child: Text('5 min')),
                    DropdownMenuItem(value: 900, child: Text('15 min')),
                    DropdownMenuItem(value: 1800, child: Text('30 min')),
                    DropdownMenuItem(value: 3600, child: Text('1 hour')),
                    DropdownMenuItem(value: 7200, child: Text('2 hours')),
                    DropdownMenuItem(value: 21600, child: Text('6 hours')),
                    DropdownMenuItem(value: 43200, child: Text('12 hours')),
                    DropdownMenuItem(value: 86400, child: Text('24 hours')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      context.read<SettingsBloc>().add(
                            UpdateAutoRefresh(
                              enabled: settings.autoRefreshEnabled,
                              intervalSeconds: value,
                            ),
                          );
                    }
                  },
                ),
              ),
              const Divider(),
              ListTile(
                title: const Text('Wallpaper Type'),
                subtitle: Text(_getWallpaperTypeDisplayText(
                    settings.wallpaperRotationType)),
                trailing: DropdownButton<WallpaperRotationType>(
                  value: settings.wallpaperRotationType,
                  items: const [
                    DropdownMenuItem(
                      value: WallpaperRotationType.publicOnly,
                      child: Text('Public Only'),
                    ),
                    DropdownMenuItem(
                      value: WallpaperRotationType.privateOnly,
                      child: Text('Private Only'),
                    ),
                    DropdownMenuItem(
                      value: WallpaperRotationType.mixed,
                      child: Text('Mixed'),
                    ),
                  ],
                  onChanged: settings.privateModeEnabled
                      ? (value) {
                          if (value != null) {
                            context
                                .read<SettingsBloc>()
                                .add(UpdateWallpaperRotationType(value));
                          }
                        }
                      : null,
                ),
              ),
              const Divider(),
              ListTile(
                title: const Text('Rotate Wallpaper Now'),
                subtitle: const Text('Manually trigger wallpaper rotation'),
                trailing: ElevatedButton.icon(
                  onPressed: () => _rotateWallpaperNow(context),
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Rotate'),
                  style: ElevatedButton.styleFrom(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBackgroundTaskSection(
      BuildContext context, AppSettings settings) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Background Tasks',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),

            // Notification toggle
            SwitchListTile(
              title: const Text('Show Notifications'),
              subtitle: const Text('Get notified when wallpaper changes'),
              value: settings.enableNotifications,
              onChanged: (value) {
                context.read<SettingsBloc>().add(UpdateNotifications(value));
              },
            ),

            if (settings.autoRefreshEnabled) ...[
              const Divider(),

              // Background task info
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .primaryContainer
                      .withOpacity(0.3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 20,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Background Rotation Info',
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      settings.refreshIntervalSeconds < 900
                          ? 'Short intervals (< 15 min) only work when app is active. Background tasks use 15-minute minimum due to Android system limitations.'
                          : 'Background wallpaper rotation is active. If it stops working, you may need to disable battery optimization.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Battery optimization button
              ListTile(
                leading: Icon(
                  Icons.battery_saver,
                  color: Theme.of(context).colorScheme.secondary,
                ),
                title: const Text('Battery Optimization'),
                subtitle: const Text(
                    'Disable battery optimization for reliable background tasks'),
                trailing: OutlinedButton(
                  onPressed: () => _openBatteryOptimizationSettings(context),
                  child: const Text('Settings'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSecuritySection(BuildContext context, AppSettings settings) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Security & Privacy',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Private Mode'),
              subtitle: const Text('Enable private wallpaper collection'),
              value: settings.privateModeEnabled,
              onChanged: (value) {
                context.read<SettingsBloc>().add(UpdatePrivateMode(value));
              },
            ),
            const Divider(),
            SwitchListTile(
              title: const Text('Biometric Authentication'),
              subtitle:
                  const Text('Require authentication for private wallpapers'),
              value: settings.biometricAuthEnabled,
              onChanged: (value) {
                context.read<SettingsBloc>().add(UpdateBiometricAuth(value));
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStorageSection(BuildContext context, AppSettings settings) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Storage & Downloads',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('WiFi Only Downloads'),
              subtitle: const Text('Download wallpapers only on WiFi'),
              value: settings.downloadOnWifiOnly,
              onChanged: (value) {
                context.read<SettingsBloc>().add(UpdateWifiOnlyDownload(value));
              },
            ),
            const Divider(),
            ListTile(
              title: const Text('Maximum Cache Size'),
              subtitle: Text('${settings.maxCacheSize} MB'),
              trailing: DropdownButton<int>(
                value: settings.maxCacheSize,
                items: const [
                  DropdownMenuItem(value: 100, child: Text('100 MB')),
                  DropdownMenuItem(value: 250, child: Text('250 MB')),
                  DropdownMenuItem(value: 500, child: Text('500 MB')),
                  DropdownMenuItem(value: 1000, child: Text('1 GB')),
                  DropdownMenuItem(value: 2000, child: Text('2 GB')),
                  DropdownMenuItem(value: 5000, child: Text('5 GB')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    context.read<SettingsBloc>().add(UpdateMaxCacheSize(value));
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppSection(BuildContext context, AppSettings settings) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'App Settings',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Enable Logging'),
              subtitle: const Text('Log app activities for debugging'),
              value: settings.logEnabled,
              onChanged: (value) {
                context.read<SettingsBloc>().add(UpdateLogging(value));
              },
            ),
            const Divider(),
            SwitchListTile(
              title: const Text('Notifications'),
              subtitle: const Text('Show notifications for wallpaper changes'),
              value: settings.enableNotifications,
              onChanged: (value) {
                context.read<SettingsBloc>().add(UpdateNotifications(value));
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionsSection(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Actions',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.restore),
              title: const Text('Reset to Defaults'),
              subtitle: const Text('Reset all settings to default values'),
              onTap: () => _showResetDialog(context),
            ),
          ],
        ),
      ),
    );
  }

  void _rotateWallpaperNow(BuildContext context) async {
    try {
      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const AlertDialog(
          content: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 16),
              Text('Rotating wallpaper...'),
            ],
          ),
        ),
      );

      // Trigger rotation
      final backgroundService = BackgroundService();
      await backgroundService.rotateWallpaperNow();

      // Close loading dialog
      if (context.mounted) {
        Navigator.of(context).pop();

        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Wallpaper rotated successfully!'),
            backgroundColor: Theme.of(context).colorScheme.primary,
            action: SnackBarAction(
              label: 'OK',
              onPressed: () {},
            ),
          ),
        );
      }
    } catch (e) {
      // Close loading dialog if still open
      if (context.mounted) {
        Navigator.of(context).pop();

        // Show error message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to rotate wallpaper: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
            action: SnackBarAction(
              label: 'OK',
              onPressed: () {},
            ),
          ),
        );
      }
    }
  }

  void _showResetDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Settings'),
        content: const Text(
          'Are you sure you want to reset all settings to their default values? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              context.read<SettingsBloc>().add(ResetSettings());
            },
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  String _getWallpaperTypeDisplayText(WallpaperRotationType type) {
    switch (type) {
      case WallpaperRotationType.publicOnly:
        return 'Rotate only public wallpapers';
      case WallpaperRotationType.privateOnly:
        return 'Rotate only private wallpapers';
      case WallpaperRotationType.mixed:
        return 'Rotate both public and private wallpapers';
    }
  }

  void _openBatteryOptimizationSettings(BuildContext context) async {
    try {
      const platform = MethodChannel('wallpaper_manager');
      await platform.invokeMethod('openBatteryOptimizationSettings');
    } catch (e) {
      // Fallback: Show manual instructions
      if (!context.mounted) return;
      _showBatteryOptimizationDialog(context);
    }
  }

  void _showBatteryOptimizationDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Battery Optimization'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'For reliable background wallpaper rotation, please disable battery optimization for this app:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 16),
            Text('1. Go to Settings > Apps > Wallpaper App'),
            SizedBox(height: 8),
            Text('2. Tap "Battery" or "Battery optimization"'),
            SizedBox(height: 8),
            Text('3. Select "Don\'t optimize" or "Allow background activity"'),
            SizedBox(height: 16),
            Text(
              'The exact steps may vary depending on your device manufacturer.',
              style: TextStyle(fontStyle: FontStyle.italic),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
