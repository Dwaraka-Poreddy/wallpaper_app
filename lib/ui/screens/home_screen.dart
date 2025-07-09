import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'dart:ui';
import '../../bloc/wallpaper/wallpaper_bloc.dart';
import '../../bloc/wallpaper/wallpaper_event.dart';
import '../../bloc/wallpaper/wallpaper_state.dart';
import '../../bloc/settings/settings_bloc.dart';
import '../../bloc/settings/settings_event.dart';
import '../../models/wallpaper.dart';
import 'wallpapers_screen.dart';
import 'settings_screen.dart';
import 'logs_screen.dart';
import '../widgets/quick_actions_card.dart';
import '../widgets/stats_card.dart';
import 'dart:io';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  // Track private authentication status globally for the home screen
  bool _isPrivateAuthenticated = false;

  @override
  void initState() {
    super.initState();

    // Ensure data loads right away when screen appears
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Load initial data
      context.read<WallpaperBloc>().add(const LoadWallpapers());
      context.read<SettingsBloc>().add(LoadSettings());
    });
  }

  void _updatePrivateAuthStatus(bool isAuthenticated) {
    setState(() {
      _isPrivateAuthenticated = isAuthenticated;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _HomeTab(isPrivateAuthenticated: _isPrivateAuthenticated),
          WallpapersScreen(onPrivateAuthChanged: _updatePrivateAuthStatus),
          const SettingsScreen(),
          const LogsScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.wallpaper_outlined),
            selectedIcon: Icon(Icons.wallpaper),
            label: 'Wallpapers',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
          NavigationDestination(
            icon: Icon(Icons.bug_report_outlined),
            selectedIcon: Icon(Icons.bug_report),
            label: 'Logs',
          ),
        ],
      ),
    );
  }
}

class _HomeTab extends StatelessWidget {
  final bool isPrivateAuthenticated;

  const _HomeTab({required this.isPrivateAuthenticated});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Wallpaper Manager',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              context.read<WallpaperBloc>().add(const LoadWallpapers());
            },
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: BlocBuilder<WallpaperBloc, WallpaperState>(
        builder: (context, wallpaperState) {
          return RefreshIndicator(
            onRefresh: () async {
              context.read<WallpaperBloc>().add(const LoadWallpapers());
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Welcome message
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Icon(
                            Icons.wallpaper,
                            size: 32,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Welcome to Wallpaper Manager',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Manage your wallpapers with ease',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Quick Actions
                  Text(
                    'Quick Actions',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const QuickActionsCard(),

                  const SizedBox(height: 24),

                  // Statistics
                  Text(
                    'Statistics',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  StatsCard(wallpaperState: wallpaperState),

                  const SizedBox(height: 24),

                  // Recent Activity (if wallpapers are loaded)
                  if (wallpaperState is WallpaperLoaded &&
                      wallpaperState.wallpapers.isNotEmpty) ...[
                    Text(
                      'Recent Wallpapers',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildRecentWallpapers(context, wallpaperState.wallpapers,
                        isPrivateAuthenticated),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildRecentWallpapers(BuildContext context,
      List<Wallpaper> wallpapers, bool isPrivateAuthenticated) {
    final recentWallpapers = wallpapers.take(4).toList();

    return SizedBox(
      height: 120,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: recentWallpapers.length,
        itemBuilder: (context, index) {
          final wallpaper = recentWallpapers[index];
          final isPrivateWallpaper = wallpaper.type == WallpaperType.private;
          final shouldBlur = isPrivateWallpaper && !isPrivateAuthenticated;

          return Container(
            width: 100,
            margin: const EdgeInsets.only(right: 12),
            child: Column(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      image: DecorationImage(
                        image: FileImage(File(wallpaper.path)),
                        fit: BoxFit.cover,
                      ),
                    ),
                    child: Stack(
                      children: [
                        // Blur overlay for private wallpapers
                        if (shouldBlur)
                          Positioned.fill(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: BackdropFilter(
                                filter:
                                    ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.3),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Center(
                                    child: Icon(
                                      Icons.lock,
                                      color: Colors.white,
                                      size: 24,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        // Tap area
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () {
                              // Navigate to wallpapers tab
                              // This would need to be implemented with proper navigation
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (isPrivateWallpaper)
                      Icon(
                        Icons.lock,
                        size: 12,
                        color: shouldBlur
                            ? Theme.of(context).colorScheme.outline
                            : Theme.of(context).colorScheme.primary,
                      ),
                    if (isPrivateWallpaper) const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        wallpaper.name,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: shouldBlur
                                  ? Theme.of(context).colorScheme.outline
                                  : null,
                            ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
