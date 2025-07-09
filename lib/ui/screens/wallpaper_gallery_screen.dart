import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'dart:io';
import '../../models/wallpaper.dart';
import '../../bloc/wallpaper/wallpaper_bloc.dart';
import '../../bloc/wallpaper/wallpaper_event.dart';

class WallpaperGalleryScreen extends StatefulWidget {
  final List<Wallpaper> wallpapers;
  final int initialIndex;

  const WallpaperGalleryScreen({
    super.key,
    required this.wallpapers,
    required this.initialIndex,
  });

  @override
  State<WallpaperGalleryScreen> createState() => _WallpaperGalleryScreenState();
}

class _WallpaperGalleryScreenState extends State<WallpaperGalleryScreen> {
  late PageController _pageController;
  late int _currentIndex;
  bool _isVisible = true;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);

    // Hide system UI for immersive experience
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    _pageController.dispose();
    // Restore system UI
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _toggleVisibility() {
    setState(() {
      _isVisible = !_isVisible;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Main gallery view
          PageView.builder(
            controller: _pageController,
            onPageChanged: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
            itemCount: widget.wallpapers.length,
            itemBuilder: (context, index) {
              final wallpaper = widget.wallpapers[index];
              return GestureDetector(
                onTap: _toggleVisibility,
                child: InteractiveViewer(
                  minScale: 0.5,
                  maxScale: 4.0,
                  child: SizedBox(
                    width: double.infinity,
                    height: double.infinity,
                    child: Image.file(
                      File(wallpaper.path),
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.broken_image,
                                color: Colors.white54,
                                size: 64,
                              ),
                              SizedBox(height: 16),
                              Text(
                                'Failed to load image',
                                style: TextStyle(
                                  color: Colors.white54,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              );
            },
          ),

          // Top overlay - App bar
          AnimatedPositioned(
            duration: const Duration(milliseconds: 300),
            top: _isVisible ? 0 : -100,
            left: 0,
            right: 0,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black54,
                    Colors.transparent,
                  ],
                ),
              ),
              child: SafeArea(
                child: AppBar(
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  leading: IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  title: Text(
                    widget.wallpapers[_currentIndex].name,
                    style: const TextStyle(color: Colors.white),
                  ),
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.info_outline, color: Colors.white),
                      onPressed: () => _showImageInfo(),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Left navigation arrow (middle of screen)
          if (_isVisible && _currentIndex > 0)
            Positioned(
              left: 16,
              top: 0,
              bottom: 0,
              child: Center(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: IconButton(
                    onPressed: () {
                      _pageController.previousPage(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                      );
                    },
                    icon: const Icon(
                      Icons.arrow_back_ios,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),

          // Right navigation arrow (middle of screen)
          if (_isVisible && _currentIndex < widget.wallpapers.length - 1)
            Positioned(
              right: 16,
              top: 0,
              bottom: 0,
              child: Center(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: IconButton(
                    onPressed: () {
                      _pageController.nextPage(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                      );
                    },
                    icon: const Icon(
                      Icons.arrow_forward_ios,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),

          // Bottom overlay - Action buttons
          AnimatedPositioned(
            duration: const Duration(milliseconds: 300),
            bottom: _isVisible ? 0 : -160,
            left: 0,
            right: 0,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black87,
                  ],
                ),
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Image counter
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${_currentIndex + 1} of ${widget.wallpapers.length}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Action buttons
                      _buildActionButtons(),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Page indicator dots
          if (_isVisible && widget.wallpapers.length > 1)
            Positioned(
              bottom: 180,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  widget.wallpapers.length,
                  (index) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: index == _currentIndex
                          ? Colors.white
                          : Colors.white38,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _showImageInfo() {
    final wallpaper = widget.wallpapers[_currentIndex];
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(wallpaper.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInfoRow('Type', wallpaper.type.name.toUpperCase()),
            _buildInfoRow('Source', wallpaper.source.name.toUpperCase()),
            _buildInfoRow('Added', _formatDate(wallpaper.createdAt)),
            if (wallpaper.lastUsed != null)
              _buildInfoRow('Last Used', _formatDate(wallpaper.lastUsed!)),
            if (wallpaper.tags.isNotEmpty)
              _buildInfoRow('Tags', wallpaper.tags.join(', ')),
            _buildInfoRow('Favorite', wallpaper.isFavorite ? 'Yes' : 'No'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  Widget _buildActionButtons() {
    final currentWallpaper = widget.wallpapers[_currentIndex];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        // Wallpaper options menu (3 dots)
        _buildActionButton(
          icon: Icons.more_vert,
          label: 'Set As',
          onTap: () => _showWallpaperOptionsMenu(),
        ),

        // Favorite toggle
        _buildActionButton(
          icon: currentWallpaper.isFavorite
              ? Icons.favorite
              : Icons.favorite_border,
          label: 'Favorite',
          onTap: () => _toggleFavorite(),
          color: currentWallpaper.isFavorite ? Colors.red[300] : null,
        ),

        // Privacy toggle
        _buildActionButton(
          icon: currentWallpaper.type == WallpaperType.private
              ? Icons.public
              : Icons.lock,
          label: currentWallpaper.type == WallpaperType.private
              ? 'Public'
              : 'Private',
          onTap: () => _toggleType(),
        ),

        // Delete
        _buildActionButton(
          icon: Icons.delete_outline,
          label: 'Delete',
          onTap: () => _deleteWallpaper(),
          color: Colors.red[300],
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? color,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.black54,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: color ?? Colors.white,
              size: 20,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: color ?? Colors.white,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _setWallpaper(bool isLockScreen) {
    final wallpaper = widget.wallpapers[_currentIndex];
    context.read<WallpaperBloc>().add(
          SetWallpaper(
            wallpaperId: wallpaper.id,
            isLockScreen: isLockScreen,
          ),
        );

    _showSuccessMessage(
      'Setting ${isLockScreen ? 'lock screen' : 'home screen'} wallpaper...',
    );
  }

  void _setBothWallpapers() {
    final wallpaper = widget.wallpapers[_currentIndex];
    context.read<WallpaperBloc>().add(
          SetBothWallpapers(wallpaper.id),
        );

    _showSuccessMessage('Setting wallpaper for both screens...');
  }

  void _toggleFavorite() {
    final wallpaper = widget.wallpapers[_currentIndex];
    context.read<WallpaperBloc>().add(
          ToggleWallpaperFavorite(wallpaper.id),
        );

    setState(() {
      // Update the local wallpaper list for immediate UI feedback
      widget.wallpapers[_currentIndex] = wallpaper.copyWith(
        isFavorite: !wallpaper.isFavorite,
      );
    });

    _showSuccessMessage(
      wallpaper.isFavorite ? 'Removed from favorites' : 'Added to favorites',
    );
  }

  void _toggleType() {
    final wallpaper = widget.wallpapers[_currentIndex];
    final newType = wallpaper.type == WallpaperType.private
        ? WallpaperType.public
        : WallpaperType.private;

    context.read<WallpaperBloc>().add(
          UpdateWallpaperType(
            wallpaperId: wallpaper.id,
            type: newType,
          ),
        );

    setState(() {
      // Update the local wallpaper list for immediate UI feedback
      widget.wallpapers[_currentIndex] = wallpaper.copyWith(type: newType);
    });

    _showSuccessMessage(
      'Moved to ${newType.name} wallpapers',
    );
  }

  void _deleteWallpaper() {
    final wallpaper = widget.wallpapers[_currentIndex];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Wallpaper'),
        content: Text('Are you sure you want to delete "${wallpaper.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();

              context.read<WallpaperBloc>().add(
                    DeleteWallpaper(wallpaper.id),
                  );

              // If this was the last wallpaper, close the gallery
              if (widget.wallpapers.length == 1) {
                Navigator.of(context).pop();
              } else {
                // Remove from local list and adjust index
                setState(() {
                  widget.wallpapers.removeAt(_currentIndex);
                  if (_currentIndex >= widget.wallpapers.length) {
                    _currentIndex = widget.wallpapers.length - 1;
                  }
                  _pageController.animateToPage(
                    _currentIndex,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                  );
                });
              }

              _showSuccessMessage('Wallpaper deleted');
            },
            child: Text(
              'Delete',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );
  }

  void _showSuccessMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showWallpaperOptionsMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.black87,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handle bar
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white38,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),

                const SizedBox(height: 20),

                // Title
                const Text(
                  'Set as Wallpaper',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 20),

                // Wallpaper options
                _buildMenuOption(
                  icon: Icons.wallpaper,
                  title: 'Home Screen',
                  subtitle: 'Set as home screen wallpaper',
                  onTap: () {
                    Navigator.of(context).pop();
                    _setWallpaper(false);
                  },
                ),

                _buildMenuOption(
                  icon: Icons.lock_outline,
                  title: 'Lock Screen',
                  subtitle: 'Set as lock screen wallpaper',
                  onTap: () {
                    Navigator.of(context).pop();
                    _setWallpaper(true);
                  },
                ),

                _buildMenuOption(
                  icon: Icons.smartphone,
                  title: 'Both Screens',
                  subtitle: 'Set as both home and lock screen wallpaper',
                  onTap: () {
                    Navigator.of(context).pop();
                    _setBothWallpapers();
                  },
                ),

                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMenuOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                color: Colors.white,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios,
              color: Colors.white38,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}
