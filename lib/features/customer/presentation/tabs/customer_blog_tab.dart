import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:greedy_bites/features/blogger/data/models/blog_post.dart';
import 'package:greedy_bites/features/blogger/data/blog_repository.dart';
import 'package:greedy_bites/features/blogger/presentation/providers/blog_provider.dart';
import 'package:greedy_bites/features/customer/presentation/providers/customer_provider.dart';
import 'package:greedy_bites/features/shared/video_player_widget.dart';

class CustomerBlogTab extends ConsumerStatefulWidget {
  const CustomerBlogTab({super.key});

  @override
  ConsumerState<CustomerBlogTab> createState() => _CustomerBlogTabState();
}

class _CustomerBlogTabState extends ConsumerState<CustomerBlogTab>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchController = TextEditingController();
  bool _isSearching = false;
  List<BlogPost> _searchResults = [];
  bool _searchLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _performSearch(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _isSearching = false;
        _searchResults = [];
      });
      return;
    }
    setState(() {
      _isSearching = true;
      _searchLoading = true;
    });

    final repo = ref.read(blogRepositoryProvider);
    final results = await repo.searchBlogPosts(query.trim());

    if (mounted) {
      setState(() {
        _searchResults = results;
        _searchLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final customerState = ref.watch(customerControllerProvider);

    // Get nearby restaurant IDs
    final nearbyRestaurantIds = customerState.nearbyRestaurants
        .where((r) => r.id != null)
        .map((r) => r.id!)
        .toList();

    // Filter blog posts based on nearby restaurants
    final allPosts = customerState.blogPosts;
    final nearbyPosts = allPosts
        .where((p) =>
            p.restaurantId != null &&
            nearbyRestaurantIds.contains(p.restaurantId))
        .toList();
    final nearbyReels = nearbyPosts.where((p) => p.isReel).toList();
    final nearbyBlogPosts = nearbyPosts.where((p) => p.isPost).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Search Bar
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (v) {
                if (v.isEmpty) {
                  setState(() {
                    _isSearching = false;
                    _searchResults = [];
                  });
                }
              },
              onSubmitted: _performSearch,
              style: GoogleFonts.outfit(fontSize: 15),
              decoration: InputDecoration(
                hintText: 'Search restaurants, food bloggers...',
                hintStyle: GoogleFonts.outfit(color: Colors.grey.shade400),
                prefixIcon:
                    Icon(Icons.search_rounded, color: Colors.grey.shade400),
                suffixIcon: _isSearching
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, size: 20),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _isSearching = false;
                            _searchResults = [];
                          });
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
            ),
          ),
        ),

        if (_isSearching) ...[
          // Search Results
          Expanded(child: _buildSearchResults()),
        ] else ...[
          const SizedBox(height: 14),

          // Tabs
          TabBar(
            controller: _tabController,
            labelColor: theme.primaryColor,
            unselectedLabelColor: Colors.grey.shade500,
            indicatorColor: theme.primaryColor,
            indicatorWeight: 3,
            dividerColor: Colors.grey.shade200,
            labelStyle: GoogleFonts.outfit(
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
            unselectedLabelStyle: GoogleFonts.outfit(
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
            tabs: [
              Tab(text: 'Nearby (${nearbyPosts.length})'),
              Tab(text: 'Reels (${nearbyReels.length})'),
              const Tab(text: 'Explore'),
            ],
          ),

          // Tab Views
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildNearbyFeed(nearbyBlogPosts, customerState.isLoading),
                _buildReelsTab(nearbyReels, customerState.isLoading),
                _buildExploreFeed(allPosts, customerState.isLoading),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // ─── SEARCH RESULTS ───
  Widget _buildSearchResults() {
    if (_searchLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_searchResults.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off_rounded,
                size: 48, color: Colors.grey.shade300),
            const SizedBox(height: 12),
            Text(
              'No results for "${_searchController.text}"',
              style: GoogleFonts.outfit(
                  fontSize: 16, color: Colors.grey.shade500),
            ),
            const SizedBox(height: 6),
            Text(
              'Try searching by restaurant name or blog title',
              style: GoogleFonts.outfit(
                  fontSize: 13, color: Colors.grey.shade400),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: _searchResults.length,
      itemBuilder: (context, index) {
        final post = _searchResults[index];
        return _BlogCard(post: post);
      },
    );
  }

  // ─── NEARBY POSTS FEED ───
  Widget _buildNearbyFeed(List<BlogPost> posts, bool isLoading) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (posts.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF0E0),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(Icons.article_rounded,
                    size: 48, color: Theme.of(context).primaryColor),
              ),
              const SizedBox(height: 20),
              Text(
                'No Blog Posts Yet',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.secondary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Blog posts about nearby restaurants will appear here. Check the Explore tab for all posts!',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                    fontSize: 14, color: Colors.grey.shade500),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        ref.read(customerControllerProvider.notifier).loadRestaurants();
      },
      child: ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: posts.length,
        itemBuilder: (context, index) {
          final post = posts[index];
          return _BlogCard(post: post);
        },
      ),
    );
  }

  // ─── REELS TAB (TikTok-style vertical scroll) ───
  Widget _buildReelsTab(List<BlogPost> reels, bool isLoading) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (reels.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFE8E5),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(Icons.videocam_rounded,
                    size: 48, color: Color(0xFFE74C3C)),
              ),
              const SizedBox(height: 20),
              Text(
                'No Reels Yet',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.secondary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Food reels for nearby restaurants will show up here!',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                    fontSize: 14, color: Colors.grey.shade500),
              ),
            ],
          ),
        ),
      );
    }

    return PageView.builder(
      scrollDirection: Axis.vertical,
      itemCount: reels.length,
      itemBuilder: (context, index) {
        final reel = reels[index];
        return _ReelCard(reel: reel);
      },
    );
  }

  // ─── EXPLORE TAB (all posts globally) ───
  Widget _buildExploreFeed(List<BlogPost> allPosts, bool isLoading) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (allPosts.isEmpty) {
      return Center(
        child: Text(
          'No blog posts available yet',
          style:
              GoogleFonts.outfit(fontSize: 16, color: Colors.grey.shade400),
        ),
      );
    }

    // Group posts by restaurant
    final Map<String, List<BlogPost>> grouped = {};
    final List<BlogPost> ungrouped = [];
    for (final post in allPosts) {
      if (post.restaurantName != null && post.restaurantName!.isNotEmpty) {
        grouped.putIfAbsent(post.restaurantName!, () => []).add(post);
      } else {
        ungrouped.add(post);
      }
    }

    return RefreshIndicator(
      onRefresh: () async {
        ref.read(customerControllerProvider.notifier).loadRestaurants();
      },
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Restaurant-grouped sections
          ...grouped.entries.map((entry) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.restaurant_rounded,
                        size: 18,
                        color: Theme.of(context).primaryColor),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        entry.key,
                        style: GoogleFonts.outfit(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.secondary,
                        ),
                      ),
                    ),
                    Text(
                      '${entry.value.length} posts',
                      style: GoogleFonts.outfit(
                          fontSize: 12, color: Colors.grey.shade500),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Horizontal scroll of posts for this restaurant
                SizedBox(
                  height: 220,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: entry.value.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (context, i) {
                      return SizedBox(
                        width: 200,
                        child: _CompactBlogCard(post: entry.value[i]),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
              ],
            );
          }),

          // Ungrouped posts
          if (ungrouped.isNotEmpty) ...[
            Text(
              'General Posts',
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.secondary,
              ),
            ),
            const SizedBox(height: 10),
            ...ungrouped.map((post) => _BlogCard(post: post)),
          ],
        ],
      ),
    );
  }
}

// ─── BLOG CARD (list form) ───
class _BlogCard extends StatelessWidget {
  final BlogPost post;

  const _BlogCard({required this.post});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image/Video placeholder
          ClipRRect(
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(18)),
            child: Container(
              height: 160,
              width: double.infinity,
              color: post.isReel
                  ? const Color(0xFF1A1A2E)
                  : Colors.grey.shade200,
              child: post.imageUrl != null && post.imageUrl!.isNotEmpty
                  ? Image.network(post.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          _mediaPlaceholder(post.isReel))
                  : _mediaPlaceholder(post.isReel),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Restaurant tag
                if (post.restaurantName != null) ...[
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
                            color: const Color(0xFF27AE60)
                                .withValues(alpha: 0.1),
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
                  const SizedBox(height: 6),
                ],
                // Title
                Text(
                  post.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.secondary,
                  ),
                ),
                const SizedBox(height: 6),
                // Content preview
                Text(
                  post.content,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 10),
                // Author + stats
                Row(
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor:
                          theme.primaryColor.withValues(alpha: 0.15),
                      child: Text(
                        post.displayAuthor.isNotEmpty
                            ? post.displayAuthor[0].toUpperCase()
                            : 'B',
                        style: TextStyle(
                          color: theme.primaryColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      post.displayAuthor,
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.secondary,
                      ),
                    ),
                    const Spacer(),
                    Icon(Icons.favorite_rounded,
                        size: 16, color: Colors.red.shade300),
                    const SizedBox(width: 4),
                    Text('${post.likes}',
                        style: GoogleFonts.outfit(
                            fontSize: 12, color: Colors.grey.shade500)),
                    const SizedBox(width: 12),
                    Icon(Icons.visibility_rounded,
                        size: 16, color: Colors.grey.shade400),
                    const SizedBox(width: 4),
                    Text('${post.views}',
                        style: GoogleFonts.outfit(
                            fontSize: 12, color: Colors.grey.shade500)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _mediaPlaceholder(bool isReel) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isReel ? Icons.play_circle_fill_rounded : Icons.image_rounded,
            size: 48,
            color: isReel ? Colors.white38 : Colors.grey.shade400,
          ),
          const SizedBox(height: 6),
          Text(
            isReel ? 'Video Reel' : 'Blog Post',
            style: GoogleFonts.outfit(
              fontSize: 12,
              color: isReel ? Colors.white38 : Colors.grey.shade400,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── COMPACT CARD (horizontal scroll in Explore) ───
class _CompactBlogCard extends StatelessWidget {
  final BlogPost post;

  const _CompactBlogCard({required this.post});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image area
          ClipRRect(
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(16)),
            child: Container(
              height: 110,
              width: double.infinity,
              color: post.isReel
                  ? const Color(0xFF1A1A2E)
                  : Colors.grey.shade200,
              child: post.imageUrl != null && post.imageUrl!.isNotEmpty
                  ? Image.network(post.imageUrl!, fit: BoxFit.cover)
                  : Center(
                      child: Icon(
                        post.isReel
                            ? Icons.play_circle_rounded
                            : Icons.image_rounded,
                        size: 36,
                        color: post.isReel
                            ? Colors.white38
                            : Colors.grey.shade400,
                      ),
                    ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Type badge
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: post.isReel
                              ? const Color(0xFFFFE8E5)
                              : const Color(0xFFFFF0E0),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          post.isReel ? '🎬 Reel' : '📝 Post',
                          style: GoogleFonts.outfit(
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (post.isCollaboration) ...[
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F5E9),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            '🤝',
                            style: GoogleFonts.outfit(fontSize: 9),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    post.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.secondary,
                    ),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Icon(Icons.favorite_rounded,
                          size: 12, color: Colors.red.shade300),
                      const SizedBox(width: 2),
                      Text('${post.likes}',
                          style: GoogleFonts.outfit(
                              fontSize: 10, color: Colors.grey.shade500)),
                      const SizedBox(width: 8),
                      Icon(Icons.visibility_rounded,
                          size: 12, color: Colors.grey.shade400),
                      const SizedBox(width: 2),
                      Text('${post.views}',
                          style: GoogleFonts.outfit(
                              fontSize: 10, color: Colors.grey.shade500)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── REEL CARD (TikTok-style fullscreen) ───
class _ReelCard extends StatelessWidget {
  final BlogPost reel;

  const _ReelCard({required this.reel});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authorName = reel.displayAuthor;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Video Player or Image Placeholder
        if (reel.imageUrl != null && reel.imageUrl!.isNotEmpty)
          VideoPlayerWidget(videoUrl: reel.imageUrl!)
        else
          Container(
            color: const Color(0xFF0A0A1A),
            child: const Center(
              child: Icon(Icons.videocam_off_rounded,
                  size: 64, color: Colors.white54),
            ),
          ),

        // Gradient Overlay
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                Colors.transparent,
                Colors.black54,
                Colors.black87,
              ],
              stops: [0.0, 0.5, 0.8, 1.0],
            ),
          ),
        ),

        // Right Action Buttons
        Positioned(
          right: 16,
          bottom: 120,
          child: Column(
            children: [
              _ReelActionButton(
                  icon: Icons.favorite_border_rounded,
                  label: '${reel.likes}'),
              const SizedBox(height: 16),
              const _ReelActionButton(
                  icon: Icons.chat_bubble_outline_rounded, label: 'Comment'),
              const SizedBox(height: 16),
              const _ReelActionButton(
                  icon: Icons.share_rounded, label: 'Share'),
              const SizedBox(height: 16),
              const _ReelActionButton(
                  icon: Icons.bookmark_border_rounded, label: 'Save'),
            ],
          ),
        ),

        // Bottom Profile and Caption
        Positioned(
          left: 16,
          right: 80,
          bottom: 30,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Restaurant tag (if any)
              if (reel.restaurantName != null) ...[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: theme.primaryColor.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.restaurant_rounded,
                          size: 14, color: Colors.white),
                      const SizedBox(width: 4),
                      Text(
                        reel.restaurantName!,
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      if (reel.isCollaboration) ...[
                        const SizedBox(width: 6),
                        const Text('🤝',
                            style: TextStyle(fontSize: 12)),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],

              // Author row
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: theme.primaryColor,
                    child: Text(
                      authorName.isNotEmpty
                          ? authorName[0].toUpperCase()
                          : 'B',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    authorName,
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: theme.primaryColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Follow',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Title
              Text(
                reel.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),

              // Content
              Text(
                reel.content,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '#food #review #restaurant',
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReelActionButton extends StatelessWidget {
  final IconData icon;
  final String label;

  const _ReelActionButton({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: const BoxDecoration(
            color: Colors.black45,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: Colors.white, size: 24),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 11,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}
