import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:greedy_bites/features/auth/presentation/providers/auth_provider.dart';
import 'package:greedy_bites/features/blogger/presentation/providers/blog_provider.dart';
import 'package:greedy_bites/features/shared/edit_profile_screen.dart';
import 'package:greedy_bites/features/shared/help_screen.dart';
import 'package:greedy_bites/features/shared/notifications_screen.dart';

class BloggerProfileTab extends ConsumerStatefulWidget {
  const BloggerProfileTab({super.key});

  @override
  ConsumerState<BloggerProfileTab> createState() => _BloggerProfileTabState();
}

class _BloggerProfileTabState extends ConsumerState<BloggerProfileTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final userId = ref.read(authControllerProvider).user?.id;
      if (userId != null) {
        ref.read(blogControllerProvider.notifier).loadAllData(userId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authState = ref.watch(authControllerProvider);
    final blogState = ref.watch(blogControllerProvider);
    final email = authState.user?.email ?? '';
    final userName = authState.displayName ?? (email.isNotEmpty ? email.split('@').first.toUpperCase() : 'USER');
    final totalPosts = blogState.counts['total'] ?? 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 16),

          // Profile Header
          CircleAvatar(
            radius: 45,
            backgroundColor: const Color(0xFFFFF0E0),
            child: Text(
              (email.isNotEmpty ? email[0] : '?').toUpperCase(),
              style: GoogleFonts.outfit(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: theme.primaryColor,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            userName,
            style: GoogleFonts.outfit(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.secondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            email,
            style: GoogleFonts.outfit(
              fontSize: 14,
              color: Colors.grey.shade500,
            ),
          ),
          const SizedBox(height: 20),

          // Stats row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _ProfileStat(value: '$totalPosts', label: 'Posts'),
              _ProfileStat(value: '0', label: 'Followers'),
              _ProfileStat(value: '0', label: 'Following'),
            ],
          ),
          const SizedBox(height: 28),

          // Menu Items — all wired
          _MenuItem(
            icon: Icons.edit_rounded,
            label: 'Edit Profile',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const EditProfileScreen()),
              );
            },
          ),
          _MenuItem(
            icon: Icons.tune_rounded,
            label: 'Blog Preferences',
            onTap: () {
              _showPreferencesSheet(context, theme);
            },
          ),
          _MenuItem(
            icon: Icons.account_balance_wallet_rounded,
            label: 'Earnings',
            onTap: () {
              _showEarningsSheet(context, theme);
            },
          ),
          _MenuItem(
            icon: Icons.bookmark_rounded,
            label: 'Saved Posts',
            onTap: () {
              _showSavedPostsSheet(context, theme);
            },
          ),
          _MenuItem(
            icon: Icons.notifications_rounded,
            label: 'Notification Settings',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (_) => const NotificationsScreen()),
              );
            },
          ),
          _MenuItem(
            icon: Icons.help_outline_rounded,
            label: 'Help & Support',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const HelpScreen()),
              );
            },
          ),
          const SizedBox(height: 8),
          _MenuItem(
            icon: Icons.logout_rounded,
            label: 'Sign Out',
            isDestructive: true,
            onTap: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: Text('Sign Out',
                      style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
                  content: Text('Are you sure you want to sign out?',
                      style: GoogleFonts.outfit()),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: Text('Cancel',
                          style: GoogleFonts.outfit(color: Colors.grey)),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        ref
                            .read(authControllerProvider.notifier)
                            .signOut();
                      },
                      child: Text('Sign Out',
                          style: GoogleFonts.outfit(
                              color: Colors.red,
                              fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _showPreferencesSheet(BuildContext context, ThemeData theme) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Blog Preferences',
                style: GoogleFonts.outfit(
                    fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            SwitchListTile(
              title: Text('Dark Mode for Editor',
                  style: GoogleFonts.outfit(fontSize: 15)),
              value: false,
              onChanged: (v) {},
              activeColor: theme.primaryColor,
            ),
            SwitchListTile(
              title: Text('Auto-save Drafts',
                  style: GoogleFonts.outfit(fontSize: 15)),
              value: true,
              onChanged: (v) {},
              activeColor: theme.primaryColor,
            ),
            SwitchListTile(
              title: Text('Show View Count on Posts',
                  style: GoogleFonts.outfit(fontSize: 15)),
              value: true,
              onChanged: (v) {},
              activeColor: theme.primaryColor,
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  void _showEarningsSheet(BuildContext context, ThemeData theme) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Earnings',
                style: GoogleFonts.outfit(
                    fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF0E0),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Text('Total Earnings',
                      style: GoogleFonts.outfit(
                          fontSize: 14, color: Colors.grey.shade600)),
                  const SizedBox(height: 8),
                  Text('₹0.00',
                      style: GoogleFonts.outfit(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: theme.primaryColor)),
                  const SizedBox(height: 4),
                  Text('No earnings yet. Keep posting!',
                      style: GoogleFonts.outfit(
                          fontSize: 13, color: Colors.grey.shade500)),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  void _showSavedPostsSheet(BuildContext context, ThemeData theme) {
    final saved = ref.read(blogControllerProvider).savedPosts;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.5,
        maxChildSize: 0.8,
        minChildSize: 0.3,
        expand: false,
        builder: (_, scrollController) => Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Saved Posts',
                  style: GoogleFonts.outfit(
                      fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              if (saved.isEmpty)
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.bookmark_border_rounded,
                            size: 48, color: Colors.grey.shade300),
                        const SizedBox(height: 8),
                        Text('No saved posts',
                            style: GoogleFonts.outfit(
                                color: Colors.grey.shade500)),
                      ],
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView.builder(
                    controller: scrollController,
                    itemCount: saved.length,
                    itemBuilder: (_, i) {
                      final post = saved[i];
                      return ListTile(
                        leading: Icon(
                          post.isReel
                              ? Icons.videocam_rounded
                              : Icons.article_rounded,
                          color: theme.primaryColor,
                        ),
                        title: Text(post.title,
                            style: GoogleFonts.outfit(
                                fontWeight: FontWeight.w600)),
                        subtitle: Text(
                            '${post.views} views • ${post.likes} likes',
                            style: GoogleFonts.outfit(
                                fontSize: 12, color: Colors.grey)),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  final String value;
  final String label;

  const _ProfileStat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.outfit(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.secondary,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 12,
            color: Colors.grey.shade500,
          ),
        ),
      ],
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isDestructive;

  const _MenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isDestructive ? Colors.red.shade400 : Colors.grey.shade600;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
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
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: isDestructive
                ? Colors.red.shade400
                : Theme.of(context).colorScheme.secondary,
          ),
        ),
        trailing: !isDestructive
            ? Icon(Icons.chevron_right_rounded, color: Colors.grey.shade400)
            : null,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        onTap: onTap,
      ),
    );
  }
}
