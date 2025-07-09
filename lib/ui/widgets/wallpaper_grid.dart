import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'dart:io';
import '../../bloc/wallpaper/wallpaper_bloc.dart';
import '../../bloc/wallpaper/wallpaper_event.dart';
import '../../bloc/wallpaper/wallpaper_state.dart';
import '../../models/wallpaper.dart';
import '../screens/wallpaper_gallery_screen.dart';

class WallpaperGrid extends StatelessWidget {
  final List<Wallpaper> wallpapers;
  final WallpaperType type;

  const WallpaperGrid({
    super.key,
    required this.wallpapers,
    required this.type,
  });

  @override
  Widget build(BuildContext context) {
    if (wallpapers.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              type == WallpaperType.public ? Icons.public : Icons.lock,
              size: 64,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(
              'No ${type.name} wallpapers',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Tap the + button to add wallpapers',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.7,
      ),
      itemCount: wallpapers.length,
      itemBuilder: (context, index) {
        final wallpaper = wallpapers[index];
        return WallpaperTile(
          wallpaper: wallpaper,
          wallpaperType: type,
        );
      },
    );
  }
}

class WallpaperTile extends StatelessWidget {
  final Wallpaper wallpaper;
  final WallpaperType wallpaperType;

  const WallpaperTile({
    super.key,
    required this.wallpaper,
    required this.wallpaperType,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _showWallpaperOptions(context),
        onLongPress: () => _openGalleryDirectly(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Wallpaper image
                  Image.file(
                    File(wallpaper.path),
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: theme.colorScheme.surfaceContainerHighest,
                        child: Icon(
                          Icons.broken_image,
                          color: theme.colorScheme.onSurfaceVariant,
                          size: 48,
                        ),
                      );
                    },
                  ),

                  // Overlay with favorite and type indicators
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (wallpaper.isFavorite)
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.favorite,
                              color: theme.colorScheme.error,
                              size: 16,
                            ),
                          ),
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            wallpaper.type == WallpaperType.public
                                ? Icons.public
                                : Icons.lock,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Source indicator
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        wallpaper.source == WallpaperSource.gallery
                            ? Icons.photo_library
                            : Icons.download,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),

                  // Expand/Gallery icon
                  Positioned(
                    bottom: 8,
                    right: 8,
                    child: GestureDetector(
                      onTap: () => _openGalleryDirectly(context),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.fullscreen,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Wallpaper info
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    wallpaper.name,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatDate(wallpaper.createdAt),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (wallpaper.tags.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 4,
                      children: wallpaper.tags.take(2).map((tag) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            tag,
                            style: theme.textTheme.labelSmall,
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  void _showWallpaperOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => WallpaperOptionsSheet(
        wallpaper: wallpaper,
        wallpaperType: wallpaperType,
      ),
    );
  }

  void _openGalleryDirectly(BuildContext context) {
    // Get wallpapers from the current tab only
    final wallpaperState = context.read<WallpaperBloc>().state;
    List<Wallpaper> tabWallpapers = [];
    int currentIndex = 0;

    if (wallpaperState is WallpaperLoaded) {
      // Get wallpapers from the current tab only
      tabWallpapers = wallpaperType == WallpaperType.public
          ? wallpaperState.publicWallpapers
          : wallpaperState.privateWallpapers;

      // Find the index of the current wallpaper in the tab
      currentIndex = tabWallpapers.indexWhere((w) => w.id == wallpaper.id);
      if (currentIndex == -1) currentIndex = 0;
    } else {
      // Fallback to just this wallpaper if state is not loaded
      tabWallpapers = [wallpaper];
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => WallpaperGalleryScreen(
          wallpapers: tabWallpapers,
          initialIndex: currentIndex,
        ),
      ),
    );
  }
}

class WallpaperOptionsSheet extends StatelessWidget {
  final Wallpaper wallpaper;
  final WallpaperType wallpaperType;

  const WallpaperOptionsSheet({
    super.key,
    required this.wallpaper,
    required this.wallpaperType,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  image: DecorationImage(
                    image: FileImage(File(wallpaper.path)),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      wallpaper.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${wallpaper.type.name.toUpperCase()} • ${wallpaper.source.name.toUpperCase()}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Actions
          _buildActionTile(
            context,
            icon: Icons.wallpaper,
            title: 'Set as Home Screen',
            onTap: () {
              Navigator.of(context).pop();
              context.read<WallpaperBloc>().add(
                    SetWallpaper(
                        wallpaperId: wallpaper.id, isLockScreen: false),
                  );
            },
          ),

          _buildActionTile(
            context,
            icon: Icons.lock_outline,
            title: 'Set as Lock Screen',
            onTap: () {
              Navigator.of(context).pop();
              context.read<WallpaperBloc>().add(
                    SetWallpaper(wallpaperId: wallpaper.id, isLockScreen: true),
                  );
            },
          ),

          _buildActionTile(
            context,
            icon: Icons.smartphone,
            title: 'Set as Both',
            onTap: () {
              Navigator.of(context).pop();
              context.read<WallpaperBloc>().add(
                    SetBothWallpapers(wallpaper.id),
                  );
            },
          ),

          const Divider(),

          _buildActionTile(
            context,
            icon: wallpaper.type == WallpaperType.private
                ? Icons.public
                : Icons.lock,
            title: wallpaper.type == WallpaperType.private
                ? 'Move to Public'
                : 'Move to Private',
            onTap: () {
              Navigator.of(context).pop();
              final newType = wallpaper.type == WallpaperType.private
                  ? WallpaperType.public
                  : WallpaperType.private;
              context.read<WallpaperBloc>().add(
                    UpdateWallpaperType(
                        wallpaperId: wallpaper.id, type: newType),
                  );
            },
          ),

          _buildActionTile(
            context,
            icon: wallpaper.isFavorite ? Icons.favorite : Icons.favorite_border,
            title: wallpaper.isFavorite
                ? 'Remove from Favorites'
                : 'Add to Favorites',
            onTap: () {
              Navigator.of(context).pop();
              context.read<WallpaperBloc>().add(
                    ToggleWallpaperFavorite(wallpaper.id),
                  );
            },
          ),

          _buildActionTile(
            context,
            icon: Icons.delete_outline,
            title: 'Delete',
            color: theme.colorScheme.error,
            onTap: () {
              Navigator.of(context).pop();
              _showDeleteConfirmation(context);
            },
          ),

          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildActionTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? color,
  }) {
    final theme = Theme.of(context);
    final effectiveColor = color ?? theme.colorScheme.onSurface;

    return ListTile(
      leading: Icon(icon, color: effectiveColor),
      title: Text(
        title,
        style: TextStyle(color: effectiveColor),
      ),
      onTap: onTap,
    );
  }

  void _showDeleteConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Wallpaper'),
        content: Text(
            'Are you sure you want to delete "${wallpaper.name}"? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              context.read<WallpaperBloc>().add(DeleteWallpaper(wallpaper.id));
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
