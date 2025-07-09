import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/wallpaper/wallpaper_bloc.dart';
import '../../bloc/wallpaper/wallpaper_event.dart';
import '../../bloc/wallpaper/wallpaper_state.dart';
import '../../models/wallpaper.dart';
import '../../services/auth_service.dart';
import '../widgets/wallpaper_grid.dart';
import '../widgets/add_wallpaper_dialog.dart';

class WallpapersScreen extends StatefulWidget {
  const WallpapersScreen({super.key});

  @override
  State<WallpapersScreen> createState() => _WallpapersScreenState();
}

class _WallpapersScreenState extends State<WallpapersScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  final AuthService _authService = AuthService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    // Load wallpapers when screen initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<WallpaperBloc>().add(const LoadWallpapers());
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Wallpapers'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Public', icon: Icon(Icons.public)),
            Tab(text: 'Private', icon: Icon(Icons.lock)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showAddWallpaperDialog(context),
            tooltip: 'Add Wallpaper',
          ),
          IconButton(
            icon: const Icon(Icons.shuffle),
            onPressed: () => _setRandomWallpaper(context),
            tooltip: 'Random Wallpaper',
          ),
        ],
      ),
      body: BlocConsumer<WallpaperBloc, WallpaperState>(
        listener: (context, state) {
          if (state is WallpaperError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
            );
          } else if (state is WallpaperOperationSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Theme.of(context).colorScheme.primary,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is WallpaperLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is WallpaperError) {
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
                    'Error loading wallpapers',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(state.message),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      context.read<WallpaperBloc>().add(const LoadWallpapers());
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          if (state is WallpaperLoaded) {
            return TabBarView(
              controller: _tabController,
              children: [
                WallpaperGrid(
                  wallpapers: state.publicWallpapers,
                  type: WallpaperType.public,
                ),
                FutureBuilder<bool>(
                  future: _checkPrivateAccess(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (snapshot.data == true) {
                      return WallpaperGrid(
                        wallpapers: state.privateWallpapers,
                        type: WallpaperType.private,
                      );
                    } else {
                      return _buildPrivateAccessDenied();
                    }
                  },
                ),
              ],
            );
          }

          // Initial state or other states
          return const Center(
            child: Text('No wallpapers loaded'),
          );
        },
      ),
    );
  }

  Future<bool> _checkPrivateAccess() async {
    return await _authService.authenticateForPrivateMode();
  }

  Widget _buildPrivateAccessDenied() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.lock_outline,
            size: 64,
            color: Theme.of(context).colorScheme.outline,
          ),
          const SizedBox(height: 16),
          Text(
            'Private wallpapers are protected',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          const Text('Please authenticate to access private wallpapers'),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              setState(() {}); // Trigger rebuild to re-check authentication
            },
            child: const Text('Authenticate'),
          ),
        ],
      ),
    );
  }

  void _showAddWallpaperDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => const AddWallpaperDialog(),
    );
  }

  void _setRandomWallpaper(BuildContext context) {
    final currentTab = _tabController.index;
    final wallpaperType =
        currentTab == 0 ? WallpaperType.public : WallpaperType.private;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Set Random Wallpaper'),
        content:
            const Text('Where would you like to set the random wallpaper?'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              context.read<WallpaperBloc>().add(
                    SetRandomWallpaper(
                        type: wallpaperType, isLockScreen: false),
                  );
            },
            child: const Text('Home Screen'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              context.read<WallpaperBloc>().add(
                    SetRandomWallpaper(type: wallpaperType, isLockScreen: true),
                  );
            },
            child: const Text('Lock Screen'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              context.read<WallpaperBloc>().add(
                    SetRandomBothWallpapers(wallpaperType),
                  );
            },
            child: const Text('Both'),
          ),
        ],
      ),
    );
  }
}
