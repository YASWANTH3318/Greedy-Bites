import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:greedy_bites/features/auth/presentation/providers/auth_provider.dart';
import 'package:greedy_bites/features/blogger/data/models/blog_post.dart';
import 'package:greedy_bites/features/blogger/presentation/providers/blog_provider.dart';
import 'package:greedy_bites/features/blogger/presentation/create_post_screen.dart';

class BloggerDashboardTab extends ConsumerStatefulWidget {
  const BloggerDashboardTab({super.key});

  @override
  ConsumerState<BloggerDashboardTab> createState() =>
      _BloggerDashboardTabState();
}

class _BloggerDashboardTabState extends ConsumerState<BloggerDashboardTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  void _loadData() {
    final userId = ref.read(authControllerProvider).user?.id;
    if (userId != null) {
      ref.read(blogControllerProvider.notifier).loadAllData(userId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authState = ref.watch(authControllerProvider);
    final blogState = ref.watch(blogControllerProvider);
    final userName = authState.displayName ??
        authState.user?.email?.split('@').first.toUpperCase() ?? 'BLOGGER';

    final totalPosts = blogState.counts['total'] ?? 0;
    final totalViews = blogState.totalViews;
    // Followers from profile - placeholder for now
    final followers = 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome back, $userName! 👋',
                  style: GoogleFonts.outfit(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.secondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "Here's what's happening with your blog today",
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    color: Colors.grey.shade500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Stats Cards Row — live data
          Row(
            children: [
              _StatCard(
                icon: Icons.article_rounded,
                iconColor: theme.primaryColor,
                iconBg: const Color(0xFFFFF0E0),
                value: '$totalPosts',
                label: 'Total Posts',
              ),
              const SizedBox(width: 12),
              _StatCard(
                icon: Icons.visibility_rounded,
                iconColor: const Color(0xFFF39C12),
                iconBg: const Color(0xFFFFF8E1),
                value: '$totalViews',
                label: 'Views Today',
              ),
              const SizedBox(width: 12),
              _StatCard(
                icon: Icons.people_rounded,
                iconColor: const Color(0xFF4A90D9),
                iconBg: const Color(0xFFE3F0FF),
                value: '$followers',
                label: 'Followers',
              ),
            ],
          ),
          const SizedBox(height: 28),

          // Recent Activity Section
          Text(
            'Recent Activity',
            style: GoogleFonts.outfit(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.secondary,
            ),
          ),
          const SizedBox(height: 16),

          if (blogState.allPosts.isEmpty)
            // Empty State
            Center(
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  Icon(Icons.feed_rounded,
                      size: 56, color: Colors.grey.shade300),
                  const SizedBox(height: 12),
                  Text(
                    'No recent activity',
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Create your first blog post to get started',
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      color: Colors.grey.shade400,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _ActionButton(
                        icon: Icons.edit_note_rounded,
                        label: 'Create Post',
                        color: theme.primaryColor,
                        onTap: () {
                          Navigator.of(context)
                              .push(MaterialPageRoute(
                                builder: (_) => const CreatePostScreen(
                                    type: 'post'),
                              ))
                              .then((_) => _loadData());
                        },
                      ),
                      const SizedBox(width: 16),
                      _ActionButton(
                        icon: Icons.videocam_rounded,
                        label: 'Create Reel',
                        color: theme.primaryColor,
                        onTap: () {
                          Navigator.of(context)
                              .push(MaterialPageRoute(
                                builder: (_) => const CreatePostScreen(
                                    type: 'reel'),
                              ))
                              .then((_) => _loadData());
                        },
                      ),
                    ],
                  ),
                ],
              ),
            )
          else
            // Show recent posts
            ...blogState.allPosts.take(5).map((post) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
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
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: post.isReel
                              ? const Color(0xFFFFE8E5)
                              : const Color(0xFFFFF0E0),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          post.isReel
                              ? Icons.videocam_rounded
                              : Icons.article_rounded,
                          color: post.isReel
                              ? const Color(0xFFE74C3C)
                              : theme.primaryColor,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              post.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.outfit(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: theme.colorScheme.secondary,
                              ),
                            ),
                            Text(
                              '${post.views} views • ${post.isPublished ? "Published" : "Draft"}',
                              style: GoogleFonts.outfit(
                                fontSize: 12,
                                color: Colors.grey.shade500,
                              ),
                            ),
                          ],
                        ),
                      ),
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
                          post.isPublished ? 'LIVE' : 'DRAFT',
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
                )),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String value;
  final String label;

  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(height: 10),
            Text(
              value,
              style: GoogleFonts.outfit(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.secondary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 11,
                color: Colors.grey.shade500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(label, style: GoogleFonts.outfit(fontSize: 13)),
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color.withOpacity(0.4)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      ),
    );
  }
}
