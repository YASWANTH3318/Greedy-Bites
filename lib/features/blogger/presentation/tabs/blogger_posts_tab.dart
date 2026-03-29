import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:greedy_bites/features/auth/presentation/providers/auth_provider.dart';
import 'package:greedy_bites/features/blogger/data/models/blog_post.dart';
import 'package:greedy_bites/features/blogger/presentation/providers/blog_provider.dart';
import 'package:greedy_bites/features/blogger/presentation/create_post_screen.dart';

class BloggerPostsTab extends ConsumerStatefulWidget {
  const BloggerPostsTab({super.key});

  @override
  ConsumerState<BloggerPostsTab> createState() => _BloggerPostsTabState();
}

class _BloggerPostsTabState extends ConsumerState<BloggerPostsTab>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  void _loadData() {
    final userId = ref.read(authControllerProvider).user?.id;
    if (userId != null) {
      ref.read(blogControllerProvider.notifier).loadAllData(userId);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final blogState = ref.watch(blogControllerProvider);
    final publishedPosts =
        blogState.allPosts.where((p) => p.isPublished).toList();
    final reels = blogState.reels;
    final drafts = blogState.drafts;

    return Column(
      children: [
        // Tab bar
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: TabBar(
            controller: _tabController,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.grey.shade500,
            indicator: BoxDecoration(
              color: theme.primaryColor,
              borderRadius: BorderRadius.circular(12),
            ),
            indicatorSize: TabBarIndicatorSize.tab,
            dividerColor: Colors.transparent,
            labelStyle:
                GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w600),
            unselectedLabelStyle: GoogleFonts.outfit(fontSize: 13),
            tabs: [
              Tab(text: 'All (${publishedPosts.length})'),
              Tab(text: 'Reels (${reels.length})'),
              Tab(text: 'Drafts (${drafts.length})'),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _PostListView(
                posts: publishedPosts,
                emptyIcon: Icons.article_rounded,
                emptyTitle: 'No Published Posts',
                emptySubtitle: 'Start sharing your food experiences!',
                buttonLabel: 'Write Your First Post',
                onCreateTap: () => _navigateToCreate('post'),
                onRefresh: _loadData,
                onDelete: _deletePost,
                onPublish: null,
              ),
              _PostListView(
                posts: reels,
                emptyIcon: Icons.videocam_rounded,
                emptyTitle: 'No Reels Yet',
                emptySubtitle: 'Create short food videos!',
                buttonLabel: 'Record Your First Reel',
                onCreateTap: () => _navigateToCreate('reel'),
                onRefresh: _loadData,
                onDelete: _deletePost,
                onPublish: null,
              ),
              _PostListView(
                posts: drafts,
                emptyIcon: Icons.edit_rounded,
                emptyTitle: 'No Drafts',
                emptySubtitle: 'Unpublished posts will appear here',
                buttonLabel: 'Start a Draft',
                onCreateTap: () => _navigateToCreate('post'),
                onRefresh: _loadData,
                onDelete: _deletePost,
                onPublish: _publishPost,
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _navigateToCreate(String type) {
    Navigator.of(context)
        .push(MaterialPageRoute(
          builder: (_) => CreatePostScreen(type: type),
        ))
        .then((_) => _loadData());
  }

  void _deletePost(BlogPost post) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Delete Post',
            style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        content: Text('Delete "${post.title}"?',
            style: GoogleFonts.outfit()),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Cancel', style: GoogleFonts.outfit(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('Delete',
                style: GoogleFonts.outfit(
                    color: Colors.red, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ref
          .read(blogControllerProvider.notifier)
          .deletePost(post.id!, post.authorId);
    }
  }

  void _publishPost(BlogPost post) async {
    final success = await ref
        .read(blogControllerProvider.notifier)
        .publishPost(post.id!, post.authorId);
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Post published!'),
          backgroundColor: Color(0xFF27AE60),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}

class _PostListView extends StatelessWidget {
  final List<BlogPost> posts;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptySubtitle;
  final String buttonLabel;
  final VoidCallback onCreateTap;
  final VoidCallback onRefresh;
  final void Function(BlogPost) onDelete;
  final void Function(BlogPost)? onPublish;

  const _PostListView({
    required this.posts,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.buttonLabel,
    required this.onCreateTap,
    required this.onRefresh,
    required this.onDelete,
    this.onPublish,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (posts.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF0E0),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(emptyIcon, size: 48, color: theme.primaryColor),
              ),
              const SizedBox(height: 20),
              Text(emptyTitle,
                  style: GoogleFonts.outfit(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.secondary)),
              const SizedBox(height: 6),
              Text(emptySubtitle,
                  style: GoogleFonts.outfit(
                      fontSize: 14, color: Colors.grey.shade500),
                  textAlign: TextAlign.center),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: onCreateTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 14),
                  elevation: 0,
                ),
                child: Text(buttonLabel,
                    style: GoogleFonts.outfit(
                        fontSize: 15, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async => onRefresh(),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        itemCount: posts.length,
        itemBuilder: (context, index) {
          final post = posts[index];
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: post.isReel
                            ? const Color(0xFFFFE8E5)
                            : const Color(0xFFFFF0E0),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        post.isReel
                            ? Icons.videocam_rounded
                            : Icons.article_rounded,
                        color: post.isReel
                            ? const Color(0xFFE74C3C)
                            : theme.primaryColor,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        post.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.secondary,
                        ),
                      ),
                    ),
                    PopupMenuButton<String>(
                      onSelected: (v) {
                        if (v == 'delete') onDelete(post);
                        if (v == 'publish' && onPublish != null) {
                          onPublish!(post);
                        }
                      },
                      itemBuilder: (ctx) => [
                        if (onPublish != null && post.isDraft)
                          const PopupMenuItem(
                            value: 'publish',
                            child: Text('Publish'),
                          ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text('Delete',
                              style: TextStyle(color: Colors.red)),
                        ),
                      ],
                    ),
                  ],
                ),
                if (post.content.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    post.content,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                        fontSize: 13, color: Colors.grey.shade600),
                  ),
                ],
                if (post.restaurantName != null && post.restaurantName!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.restaurant_rounded,
                          size: 14, color: theme.primaryColor),
                      const SizedBox(width: 4),
                      Text(
                        post.restaurantName!,
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: theme.primaryColor,
                        ),
                      ),
                      if (post.isCollaboration) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F5E9),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '🤝 Collab',
                            style: GoogleFonts.outfit(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF27AE60),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.visibility_rounded,
                        size: 14, color: Colors.grey.shade400),
                    const SizedBox(width: 4),
                    Text('${post.views}',
                        style: GoogleFonts.outfit(
                            fontSize: 12, color: Colors.grey.shade500)),
                    const SizedBox(width: 12),
                    Icon(Icons.favorite_rounded,
                        size: 14, color: Colors.grey.shade400),
                    const SizedBox(width: 4),
                    Text('${post.likes}',
                        style: GoogleFonts.outfit(
                            fontSize: 12, color: Colors.grey.shade500)),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: post.isPublished
                            ? const Color(0xFFE8F8EF)
                            : const Color(0xFFFFF8E1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        post.isPublished ? 'Published' : 'Draft',
                        style: GoogleFonts.outfit(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: post.isPublished
                              ? const Color(0xFF27AE60)
                              : const Color(0xFFF39C12),
                        ),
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
