import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import '../../bloc/wallpaper/wallpaper_bloc.dart';
import '../../bloc/wallpaper/wallpaper_event.dart';
import '../../models/wallpaper.dart';
import '../widgets/add_wallpaper_dialog.dart';

class QuickActionsCard extends StatelessWidget {
  const QuickActionsCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _buildActionButton(
                    context,
                    icon: Icons.add_photo_alternate,
                    label: 'Add from Gallery',
                    onTap: () => _pickFromGallery(context),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildActionButton(
                    context,
                    icon: Icons.download,
                    label: 'Download URL',
                    onTap: () => _showUrlDialog(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildActionButton(
                    context,
                    icon: Icons.shuffle,
                    label: 'Random Public',
                    onTap: () =>
                        _setRandomWallpaper(context, WallpaperType.public),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildActionButton(
                    context,
                    icon: Icons.lock,
                    label: 'Random Private',
                    onTap: () =>
                        _setRandomWallpaper(context, WallpaperType.private),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(
            color: theme.colorScheme.outline.withOpacity(0.2),
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 32,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: theme.textTheme.labelMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickFromGallery(BuildContext context) async {
    final picker = ImagePicker();
    final result = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 100, // Use original quality
      requestFullMetadata: false, // Don't request metadata
    );

    if (result != null) {
      if (context.mounted) {
        showDialog(
          context: context,
          builder: (context) => AddWallpaperDialog(imagePath: result.path),
        );
      }
    }
  }

  void _showUrlDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => const AddWallpaperDialog(),
    );
  }

  void _setRandomWallpaper(BuildContext context, WallpaperType type) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Set Random ${type.name.toUpperCase()} Wallpaper'),
        content:
            const Text('Where would you like to set the random wallpaper?'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              context.read<WallpaperBloc>().add(
                    SetRandomWallpaper(type: type, isLockScreen: false),
                  );
            },
            child: const Text('Home Screen'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              context.read<WallpaperBloc>().add(
                    SetRandomWallpaper(type: type, isLockScreen: true),
                  );
            },
            child: const Text('Lock Screen'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              context.read<WallpaperBloc>().add(
                    SetRandomBothWallpapers(type),
                  );
            },
            child: const Text('Both'),
          ),
        ],
      ),
    );
  }
}
