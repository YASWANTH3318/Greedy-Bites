import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:greedy_bites/core/providers/core_providers.dart';
import 'package:greedy_bites/features/restaurant/presentation/providers/restaurant_provider.dart';

class AmbiancePhotosScreen extends ConsumerStatefulWidget {
  const AmbiancePhotosScreen({super.key});

  @override
  ConsumerState<AmbiancePhotosScreen> createState() => _AmbiancePhotosScreenState();
}

class _AmbiancePhotosScreenState extends ConsumerState<AmbiancePhotosScreen> {
  final ImagePicker _picker = ImagePicker();
  List<File> _selectedFiles = [];
  bool _isUploading = false;

  Future<void> _pickPhotos() async {
    try {
      final List<XFile> images = await _picker.pickMultiImage(limit: 5);
      if (images.isNotEmpty) {
        setState(() {
          _selectedFiles = images.map((x) => File(x.path)).toList();
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error selecting photos: $e')),
        );
      }
    }
  }

  Future<void> _uploadPhotos() async {
    if (_selectedFiles.isEmpty) return;

    setState(() => _isUploading = true);

    try {
      final storage = ref.read(storageServiceProvider);
      
      final uploadedUrls = await storage.uploadMultipleFiles(
        files: _selectedFiles,
        bucketName: 'media',
        prefix: 'ambiance',
      );

      if (uploadedUrls.isNotEmpty) {
        // Update restaurant profile with new photos
        final restaurantState = ref.read(restaurantControllerProvider);
        if (restaurantState.restaurant != null) {
          final currentPhotos = restaurantState.restaurant?.ambiancePhotos ?? [];
          final newPhotos = [...currentPhotos, ...uploadedUrls];

          await ref.read(restaurantControllerProvider.notifier)
              .updateRestaurant({'ambiance_photos': newPhotos.join(',')});

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Ambiance photos updated!'),
                backgroundColor: Color(0xFF27AE60),
                behavior: SnackBarBehavior.floating,
              ),
            );
            setState(() {
              _selectedFiles = [];
            });
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error uploading photos: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _deletePhoto(String url) async {
    final restaurantState = ref.read(restaurantControllerProvider);
    if (restaurantState.restaurant != null) {
      final currentPhotos = List<String>.from(restaurantState.restaurant!.ambiancePhotos);
      currentPhotos.remove(url);

      await ref.read(restaurantControllerProvider.notifier)
          .updateRestaurant({'ambiance_photos': currentPhotos.join(',')});
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final restaurantState = ref.watch(restaurantControllerProvider);
    final currentPhotos = restaurantState.restaurant?.ambiancePhotos ?? [];

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFFF8F0),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded,
              color: theme.colorScheme.secondary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Ambiance Photos',
          style: GoogleFonts.outfit(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.secondary,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Current Photos
            if (currentPhotos.isNotEmpty) ...[
              Text(
                'Current Photos',
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.secondary,
                ),
              ),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemCount: currentPhotos.length,
                itemBuilder: (context, index) {
                  return Stack(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          image: DecorationImage(
                            image: NetworkImage(currentPhotos[index]),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: GestureDetector(
                          onTap: () => _deletePhoto(currentPhotos[index]),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Colors.black54,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.close_rounded,
                                size: 14, color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
            ],

            // Add new photos
            Text(
              'Add New Photos',
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.secondary,
              ),
            ),
            const SizedBox(height: 12),
            if (_selectedFiles.isNotEmpty) ...[
              SizedBox(
                height: 100,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _selectedFiles.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final file = _selectedFiles[index];
                    return Stack(
                      children: [
                        Container(
                          width: 100,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            image: DecorationImage(
                              image: FileImage(file),
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        Positioned(
                          top: 4,
                          right: 4,
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedFiles.removeAt(index);
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: Colors.black54,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.close_rounded,
                                  size: 14, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
            ] else ...[
              GestureDetector(
                onTap: _pickPhotos,
                child: Container(
                  height: 140,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.grey.shade300,
                      width: 1.5,
                      style: BorderStyle.solid,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_photo_alternate_rounded,
                        size: 40,
                        color: theme.primaryColor.withValues(alpha: 0.6),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Tap to select photos',
                        style: GoogleFonts.outfit(
                          fontSize: 14,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Upload button
            if (_selectedFiles.isNotEmpty)
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isUploading ? null : _uploadPhotos,
                  icon: _isUploading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.cloud_upload_rounded, size: 20),
                  label: Text(
                    _isUploading ? 'Uploading...' : 'Upload Selected Photos',
                    style: GoogleFonts.outfit(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
