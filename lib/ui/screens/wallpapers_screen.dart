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
  final void Function(bool)? onPrivateAuthChanged;

  const WallpapersScreen({super.key, this.onPrivateAuthChanged});

  @override
  State<WallpapersScreen> createState() => _WallpapersScreenState();
}

class _WallpapersScreenState extends State<WallpapersScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late TabController _tabController;
  final AuthService _authService = AuthService();
  bool _isPrivateAuthenticated = false;
  bool _isAuthenticating = false;

  // Store last known wallpapers to prevent disappearing during operations
  List<Wallpaper> _lastKnownPublicWallpapers = [];
  List<Wallpaper> _lastKnownPrivateWallpapers = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    // Listen to tab changes
    _tabController.addListener(_onTabChanged);

    // Load wallpapers when screen initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<WallpaperBloc>().add(const LoadWallpapers());
    });

    // Add the observer
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();

    // Remove the observer
    WidgetsBinding.instance.removeObserver(this);

    super.dispose();
  }

  void _onTabChanged() {
    if (_tabController.index == 1 &&
        !_isPrivateAuthenticated &&
        !_isAuthenticating) {
      // User is trying to access private tab and hasn't authenticated yet
      // Automatically trigger authentication immediately
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _authenticateForPrivateAccess();
      });
    }
  }

  Future<void> _authenticateForPrivateAccess() async {
    if (_isAuthenticating) {
      return;
    }

    setState(() {
      _isAuthenticating = true;
    });

    try {
      final success = await _authService.authenticateForPrivateMode();

      if (mounted) {
        setState(() {
          _isPrivateAuthenticated = success;
          _isAuthenticating = false;
        });

        // Notify parent widget about authentication status change
        widget.onPrivateAuthChanged?.call(success);

        if (!success) {
          // Clear previous SnackBars and show new one
          ScaffoldMessenger.of(context).clearSnackBars();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'Authentication failed or was cancelled. Tap "Authenticate" to try again.'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 4),
            ),
          );
        } else {
          // Clear any previous error messages
          ScaffoldMessenger.of(context).clearSnackBars();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Authentication successful!'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isAuthenticating = false;
        });

        // Clear previous SnackBars and show error
        ScaffoldMessenger.of(context).clearSnackBars();

        String errorMessage = 'Authentication error: $e';
        if (e.toString().contains('no_fragment_activity')) {
          errorMessage =
              'Biometric authentication unavailable. Please ensure your device has biometric authentication enabled.';
        } else if (e.toString().contains('NotAvailable')) {
          errorMessage =
              'Biometric authentication is not available on this device.';
        } else if (e.toString().contains('NotEnrolled')) {
          errorMessage =
              'No biometric credentials enrolled. Please set up fingerprint or face unlock in device settings.';
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    // Reset authentication when app goes to background for security
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _resetPrivateAuthentication();
    }
  }

  void _resetPrivateAuthentication() {
    if (_isPrivateAuthenticated) {
      setState(() {
        _isPrivateAuthenticated = false;
      });

      // Notify parent widget about authentication status change
      widget.onPrivateAuthChanged?.call(false);

      // Switch back to public tab if user was on private tab
      if (_tabController.index == 1) {
        _tabController.animateTo(0);
      }
    }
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
            icon: const Icon(Icons.refresh),
            onPressed: () {
              context.read<WallpaperBloc>().add(const LoadWallpapers());
            },
            tooltip: 'Refresh',
          ),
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
            ScaffoldMessenger.of(context).clearSnackBars();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
            );
          } else if (state is WallpaperOperationSuccess) {
            ScaffoldMessenger.of(context).clearSnackBars();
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

          if (state is WallpaperLoaded ||
              state is WallpaperOperationSuccess ||
              state is WallpaperOperationInProgress) {
            // Extract wallpaper lists from either state type
            List<Wallpaper> publicWallpapers = [];
            List<Wallpaper> privateWallpapers = [];

            if (state is WallpaperLoaded) {
              publicWallpapers = state.publicWallpapers;
              privateWallpapers = state.privateWallpapers;
              // Update stored wallpapers
              _lastKnownPublicWallpapers = publicWallpapers;
              _lastKnownPrivateWallpapers = privateWallpapers;
            } else if (state is WallpaperOperationSuccess) {
              publicWallpapers = state.publicWallpapers;
              privateWallpapers = state.privateWallpapers;
              // Update stored wallpapers
              _lastKnownPublicWallpapers = publicWallpapers;
              _lastKnownPrivateWallpapers = privateWallpapers;
            } else if (state is WallpaperOperationInProgress) {
              // Use last known wallpapers during operation
              publicWallpapers = _lastKnownPublicWallpapers;
              privateWallpapers = _lastKnownPrivateWallpapers;
            }

            return Stack(
              children: [
                TabBarView(
                  controller: _tabController,
                  children: [
                    WallpaperGrid(
                      wallpapers: publicWallpapers,
                      type: WallpaperType.public,
                    ),
                    _buildPrivateTab(privateWallpapers),
                  ],
                ),
                // Show loading indicator at the bottom during operations
                if (state is WallpaperOperationInProgress)
                  Positioned(
                    bottom: 16,
                    left: 16,
                    right: 16,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                state.operation,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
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

  Widget _buildPrivateTab(List<Wallpaper> privateWallpapers) {
    if (_isAuthenticating) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Authenticating...'),
          ],
        ),
      );
    }

    if (_isPrivateAuthenticated) {
      return WallpaperGrid(
        wallpapers: privateWallpapers,
        type: WallpaperType.private,
      );
    } else {
      return _buildPrivateAccessDenied();
    }
  }

  Widget _buildPrivateAccessDenied() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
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
            const Text(
              'Please use biometric authentication to access private wallpapers',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _authenticateForPrivateAccess,
                icon: const Icon(Icons.fingerprint),
                label: const Text('Authenticate'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  _tabController.animateTo(0);
                },
                icon: const Icon(Icons.public),
                label: const Text('Switch to Public Tab'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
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
