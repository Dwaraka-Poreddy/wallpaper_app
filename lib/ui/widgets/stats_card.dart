import 'package:flutter/material.dart';
import '../../bloc/wallpaper/wallpaper_state.dart';

class StatsCard extends StatelessWidget {
  final WallpaperState wallpaperState;

  const StatsCard({
    super.key,
    required this.wallpaperState,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    int totalWallpapers = 0;
    int publicWallpapers = 0;
    int privateWallpapers = 0;
    int favoriteWallpapers = 0;

    if (wallpaperState is WallpaperLoaded) {
      final state = wallpaperState as WallpaperLoaded;
      totalWallpapers = state.wallpapers.length;
      publicWallpapers = state.publicWallpapers.length;
      privateWallpapers = state.privateWallpapers.length;
      favoriteWallpapers = state.wallpapers.where((w) => w.isFavorite).length;
    } else if (wallpaperState is WallpaperOperationSuccess) {
      final state = wallpaperState as WallpaperOperationSuccess;
      totalWallpapers = state.wallpapers.length;
      publicWallpapers = state.publicWallpapers.length;
      privateWallpapers = state.privateWallpapers.length;
      favoriteWallpapers = state.wallpapers.where((w) => w.isFavorite).length;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    context,
                    icon: Icons.wallpaper,
                    label: 'Total',
                    value: totalWallpapers.toString(),
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildStatItem(
                    context,
                    icon: Icons.public,
                    label: 'Public',
                    value: publicWallpapers.toString(),
                    color: theme.colorScheme.secondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    context,
                    icon: Icons.lock,
                    label: 'Private',
                    value: privateWallpapers.toString(),
                    color: theme.colorScheme.tertiary,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildStatItem(
                    context,
                    icon: Icons.favorite,
                    label: 'Favorites',
                    value: favoriteWallpapers.toString(),
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: color,
            size: 24,
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
