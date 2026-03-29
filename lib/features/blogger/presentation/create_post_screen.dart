import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:greedy_bites/core/providers/core_providers.dart';
import 'package:greedy_bites/features/auth/presentation/providers/auth_provider.dart';
import 'package:greedy_bites/features/blogger/data/models/blog_post.dart';
import 'package:greedy_bites/features/blogger/presentation/providers/blog_provider.dart';
import 'package:greedy_bites/features/blogger/data/blog_repository.dart';

class CreatePostScreen extends ConsumerStatefulWidget {
  final String type; // 'post' or 'reel'

  const CreatePostScreen({super.key, required this.type});

  @override
  ConsumerState<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends ConsumerState<CreatePostScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _contentController;
  bool _isSaving = false;

  // Restaurant association
  List<Map<String, String>> _restaurantOptions = [];
  String? _selectedRestaurantId;
  String? _selectedRestaurantName;
  bool _isCollaboration = false;
  bool _loadingRestaurants = true;

  // Media
  List<File> _selectedMedia = [];
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _contentController = TextEditingController();
    _loadRestaurants();
  }

  Future<void> _loadRestaurants() async {
    final repo = ref.read(blogRepositoryProvider);
    final options = await repo.getRestaurantOptions();
    if (mounted) {
      setState(() {
        _restaurantOptions = options;
        _loadingRestaurants = false;
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _pickMedia() async {
    try {
      if (widget.type == 'reel') {
        final XFile? video = await _picker.pickVideo(source: ImageSource.gallery);
        if (video != null) {
          setState(() {
            _selectedMedia = [File(video.path)];
          });
        }
      } else {
        final List<XFile> images = await _picker.pickMultiImage(limit: 5);
        if (images.isNotEmpty) {
          setState(() {
            _selectedMedia = images.map((x) => File(x.path)).toList();
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error selecting media: $e')),
        );
      }
    }
  }

  Future<void> _save({required String status}) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final userId = ref.read(authControllerProvider).user?.id;
    if (userId == null) return;

    final storage = ref.read(storageServiceProvider);
    
    List<String> uploadedUrls = [];
    if (_selectedMedia.isNotEmpty) {
      uploadedUrls = await storage.uploadMultipleFiles(
        files: _selectedMedia,
        bucketName: 'media',
        prefix: widget.type,
      );
    }

    final post = BlogPost(
      authorId: userId,
      title: _titleController.text.trim(),
      content: _contentController.text.trim(),
      type: widget.type,
      status: status,
      restaurantId: _selectedRestaurantId,
      restaurantName: _selectedRestaurantName,
      isCollaboration: _isCollaboration,
      imageUrl: uploadedUrls.isNotEmpty ? uploadedUrls.first : null,
      mediaUrls: uploadedUrls,
    );

    final success =
        await ref.read(blogControllerProvider.notifier).createPost(post);

    setState(() => _isSaving = false);

    if (success && mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(status == 'published'
              ? '${widget.type == 'reel' ? 'Reel' : 'Post'} published!'
              : 'Saved as draft!'),
          backgroundColor: const Color(0xFF27AE60),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isReel = widget.type == 'reel';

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
          isReel ? 'Create Reel' : 'Create Post',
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
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Type indicator
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isReel
                      ? const Color(0xFFFFE8E5)
                      : const Color(0xFFFFF0E0),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(
                      isReel
                          ? Icons.videocam_rounded
                          : Icons.edit_note_rounded,
                      color: isReel
                          ? const Color(0xFFE74C3C)
                          : theme.primaryColor,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      isReel
                          ? 'Creating a short video reel'
                          : 'Creating a blog post',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: theme.colorScheme.secondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ═══════ RESTAURANT SELECTOR ═══════
              Text(
                'Tag Restaurant',
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.secondary,
                ),
              ),
              const SizedBox(height: 8),
              _loadingRestaurants
                  ? Container(
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Center(
                          child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2))),
                    )
                  : Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: DropdownButtonFormField<String>(
                        value: _selectedRestaurantId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                        ),
                        hint: Row(
                          children: [
                            Icon(Icons.restaurant_rounded,
                                size: 18, color: Colors.grey.shade400),
                            const SizedBox(width: 8),
                            Text(
                              'Select a Restaurant (optional)',
                              style: GoogleFonts.outfit(
                                  color: Colors.grey.shade400, fontSize: 15),
                            ),
                          ],
                        ),
                        items: [
                          DropdownMenuItem<String>(
                            value: null,
                            child: Text('None (General Post)',
                                style: GoogleFonts.outfit(fontSize: 15)),
                          ),
                          ..._restaurantOptions.map((r) {
                            return DropdownMenuItem<String>(
                              value: r['id'],
                              child: Row(
                                children: [
                                  Icon(Icons.store_rounded,
                                      size: 18, color: theme.primaryColor),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(r['name']!,
                                        style: GoogleFonts.outfit(
                                            fontSize: 15),
                                        overflow: TextOverflow.ellipsis),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                        onChanged: (v) {
                          setState(() {
                            _selectedRestaurantId = v;
                            _selectedRestaurantName = _restaurantOptions
                                .where((r) => r['id'] == v)
                                .map((r) => r['name'])
                                .firstOrNull;
                          });
                        },
                      ),
                    ),
              const SizedBox(height: 6),
              Text(
                'Tagging a restaurant helps customers discover your content when browsing that restaurant.',
                style: GoogleFonts.outfit(
                  fontSize: 11,
                  color: Colors.grey.shade500,
                ),
              ),

              // Collaboration toggle (only if restaurant is selected)
              if (_selectedRestaurantId != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: _isCollaboration
                        ? const Color(0xFFE8F5E9)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _isCollaboration
                          ? const Color(0xFF27AE60)
                          : Colors.grey.shade200,
                    ),
                  ),
                  child: SwitchListTile(
                    value: _isCollaboration,
                    onChanged: (v) => setState(() => _isCollaboration = v),
                    title: Text(
                      '🤝 Collaboration / Promotion',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.secondary,
                      ),
                    ),
                    subtitle: Text(
                      'Mark this as a promoted collaboration with the restaurant',
                      style: GoogleFonts.outfit(
                          fontSize: 11, color: Colors.grey.shade500),
                    ),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    activeColor: const Color(0xFF27AE60),
                  ),
                ),
              ],
              const SizedBox(height: 24),

              // Title
              Text(
                'Title',
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.secondary,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _titleController,
                validator: (v) =>
                    v!.trim().isEmpty ? 'Title is required' : null,
                style: GoogleFonts.outfit(fontSize: 15),
                decoration: InputDecoration(
                  hintText: isReel
                      ? 'e.g. Amazing Street Food in Hyderabad!'
                      : 'e.g. Best Biryani Places in the City',
                  hintStyle:
                      GoogleFonts.outfit(color: Colors.grey.shade400),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 14),
                ),
              ),
              const SizedBox(height: 20),

              // Content
              Text(
                isReel ? 'Description / Review' : 'Content / Feedback',
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.secondary,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _contentController,
                maxLines: isReel ? 4 : 10,
                validator: (v) =>
                    v!.trim().isEmpty ? 'Content is required' : null,
                style: GoogleFonts.outfit(fontSize: 15),
                decoration: InputDecoration(
                  hintText: isReel
                      ? 'Share your experience, review the food...'
                      : 'Write your blog post, describe the ambiance, food quality...',
                  hintStyle:
                      GoogleFonts.outfit(color: Colors.grey.shade400),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.all(16),
                ),
              ),
              const SizedBox(height: 20),

              // ═══════ MEDIA UPLOAD PLACEHOLDER ═══════
              Text(
                isReel ? 'Upload Video' : 'Upload Photos',
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.secondary,
                ),
              ),
              const SizedBox(height: 8),
              if (_selectedMedia.isNotEmpty) ...[
                // Selected Media Preview
                Container(
                  height: 140,
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _selectedMedia.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final file = _selectedMedia[index];
                      return Stack(
                        children: [
                          Container(
                            width: 140,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: isReel
                                ? Center(
                                    child: Icon(Icons.videocam_rounded,
                                        size: 48,
                                        color: theme.primaryColor.withValues(alpha: 0.6)))
                                : Image.file(file, fit: BoxFit.cover),
                          ),
                          Positioned(
                            top: 4,
                            right: 4,
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  _selectedMedia.removeAt(index);
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: Colors.black54,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.close_rounded,
                                    size: 16, color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                GestureDetector(
                  onTap: _pickMedia,
                  child: Text(
                    '+ Add more',
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: theme.primaryColor,
                    ),
                  ),
                ),
              ] else ...[
                GestureDetector(
                  onTap: _pickMedia,
                  child: Container(
                    height: isReel ? 180 : 140,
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
                          isReel ? Icons.video_call_rounded : Icons.add_photo_alternate_rounded,
                          size: 40,
                          color: theme.primaryColor.withValues(alpha: 0.6),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          isReel
                              ? 'Tap to upload your reel video'
                              : 'Tap to upload photos',
                          style: GoogleFonts.outfit(
                            fontSize: 14,
                            color: Colors.grey.shade500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isReel
                              ? 'Supports MP4 (local gallery)'
                              : 'You can add up to 5 photos',
                          style: GoogleFonts.outfit(
                              fontSize: 11, color: Colors.grey.shade400),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 32),

              // Publish button
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed:
                      _isSaving ? null : () => _save(status: 'published'),
                  icon: const Icon(Icons.publish_rounded, size: 20),
                  label: Text(
                    'Publish Now',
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
              const SizedBox(height: 12),

              // Save as Draft
              SizedBox(
                height: 52,
                child: OutlinedButton.icon(
                  onPressed:
                      _isSaving ? null : () => _save(status: 'draft'),
                  icon: const Icon(Icons.save_outlined, size: 20),
                  label: Text(
                    'Save as Draft',
                    style: GoogleFonts.outfit(
                        fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.primaryColor,
                    side: BorderSide(
                        color: theme.primaryColor.withValues(alpha: 0.4)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
