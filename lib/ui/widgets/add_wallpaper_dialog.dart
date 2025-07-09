import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../../bloc/wallpaper/wallpaper_bloc.dart';
import '../../bloc/wallpaper/wallpaper_event.dart';
import '../../models/wallpaper.dart';

class AddWallpaperDialog extends StatefulWidget {
  final String? imagePath;

  const AddWallpaperDialog({
    super.key,
    this.imagePath,
  });

  @override
  State<AddWallpaperDialog> createState() => _AddWallpaperDialogState();
}

class _AddWallpaperDialogState extends State<AddWallpaperDialog> {
  final _formKey = GlobalKey<FormState>();
  final _urlController = TextEditingController();

  WallpaperType _selectedType = WallpaperType.public;
  bool _isFromGallery = false;
  String? _selectedImagePath;

  @override
  void initState() {
    super.initState();
    if (widget.imagePath != null) {
      _isFromGallery = true;
      _selectedImagePath = widget.imagePath;
    }
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      title: Text(_isFromGallery ? 'Add from Gallery' : 'Add Wallpaper'),
      content: SizedBox(
        width: double.maxFinite,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Source selection (if not from gallery)
              if (!_isFromGallery) ...[
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Theme.of(context)
                          .colorScheme
                          .outline
                          .withOpacity(0.5),
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              _isFromGallery = true;
                              _selectedImagePath = null;
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: _isFromGallery
                                  ? Theme.of(context)
                                      .colorScheme
                                      .primaryContainer
                                  : null,
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(7),
                                bottomLeft: Radius.circular(7),
                              ),
                            ),
                            child: Center(
                              child: Text(
                                'Gallery',
                                style: TextStyle(
                                  color: _isFromGallery
                                      ? Theme.of(context)
                                          .colorScheme
                                          .onPrimaryContainer
                                      : Theme.of(context).colorScheme.onSurface,
                                  fontWeight: _isFromGallery
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              _isFromGallery = false;
                              _selectedImagePath = null;
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: !_isFromGallery
                                  ? Theme.of(context)
                                      .colorScheme
                                      .primaryContainer
                                  : null,
                              borderRadius: const BorderRadius.only(
                                topRight: Radius.circular(7),
                                bottomRight: Radius.circular(7),
                              ),
                            ),
                            child: Center(
                              child: Text(
                                'URL',
                                style: TextStyle(
                                  color: !_isFromGallery
                                      ? Theme.of(context)
                                          .colorScheme
                                          .onPrimaryContainer
                                      : Theme.of(context).colorScheme.onSurface,
                                  fontWeight: !_isFromGallery
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Image source input
              if (_isFromGallery) ...[
                if (_selectedImagePath != null)
                  Container(
                    height: 120,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: theme.colorScheme.outline.withOpacity(0.5),
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(
                        File(_selectedImagePath!),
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
                    ),
                  )
                else
                  ElevatedButton(
                    onPressed: _pickImage,
                    child: const Text('Select Image from Gallery'),
                  ),
              ] else ...[
                TextFormField(
                  controller: _urlController,
                  decoration: const InputDecoration(
                    labelText: 'Image URL',
                    hintText: 'https://example.com/image.jpg',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter an image URL';
                    }
                    final uri = Uri.tryParse(value);
                    if (uri?.hasAbsolutePath != true) {
                      return 'Please enter a valid URL';
                    }
                    return null;
                  },
                ),
              ],

              const SizedBox(height: 16),

              // Type selection
              DropdownButtonFormField<WallpaperType>(
                value: _selectedType,
                decoration: const InputDecoration(
                  labelText: 'Visibility',
                  border: OutlineInputBorder(),
                ),
                items: WallpaperType.values.map((type) {
                  return DropdownMenuItem(
                    value: type,
                    child: Row(
                      children: [
                        Icon(
                          type == WallpaperType.public
                              ? Icons.public
                              : Icons.lock,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(type.name.toUpperCase()),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedType = value!;
                  });
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _canSubmit() ? _submit : null,
          child: const Text('Add Wallpaper'),
        ),
      ],
    );
  }

  bool _canSubmit() {
    if (_isFromGallery) {
      return _selectedImagePath != null;
    } else {
      return _urlController.text.isNotEmpty;
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final result = await picker.pickImage(source: ImageSource.gallery);

    if (result != null) {
      setState(() {
        _selectedImagePath = result.path;
      });
    }
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      // Generate a simple name based on timestamp
      final name = 'Wallpaper ${DateTime.now().millisecondsSinceEpoch}';
      final tags = <String>[]; // No tags in simplified version

      if (_isFromGallery && _selectedImagePath != null) {
        context.read<WallpaperBloc>().add(
              AddWallpaperFromGallery(
                imagePath: _selectedImagePath!,
                name: name,
                type: _selectedType,
                tags: tags,
              ),
            );
      } else if (!_isFromGallery) {
        context.read<WallpaperBloc>().add(
              AddWallpaperFromUrl(
                url: _urlController.text.trim(),
                name: name,
                type: _selectedType,
                tags: tags,
              ),
            );
      }

      Navigator.of(context).pop();
    }
  }
}
