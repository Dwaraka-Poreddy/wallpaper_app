import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/settings/settings_bloc.dart';
import '../../bloc/settings/settings_event.dart';
import '../../bloc/settings/settings_state.dart';
import '../../models/app_settings.dart';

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
                        intervalMinutes: settings.refreshIntervalMinutes,
                      ),
                    );
              },
            ),
            if (settings.autoRefreshEnabled) ...[
              const Divider(),
              ListTile(
                title: const Text('Refresh Interval'),
                subtitle: Text('${settings.refreshIntervalMinutes} minutes'),
                trailing: DropdownButton<int>(
                  value: settings.refreshIntervalMinutes,
                  items: const [
                    DropdownMenuItem(value: 15, child: Text('15 min')),
                    DropdownMenuItem(value: 30, child: Text('30 min')),
                    DropdownMenuItem(value: 60, child: Text('1 hour')),
                    DropdownMenuItem(value: 120, child: Text('2 hours')),
                    DropdownMenuItem(value: 360, child: Text('6 hours')),
                    DropdownMenuItem(value: 720, child: Text('12 hours')),
                    DropdownMenuItem(value: 1440, child: Text('24 hours')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      context.read<SettingsBloc>().add(
                            UpdateAutoRefresh(
                              enabled: settings.autoRefreshEnabled,
                              intervalMinutes: value,
                            ),
                          );
                    }
                  },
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
}
