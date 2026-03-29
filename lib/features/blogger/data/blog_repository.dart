import 'package:flutter/foundation.dart';
import 'package:greedy_bites/features/blogger/data/models/blog_post.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class BlogRepository {
  final SupabaseClient _supabase;

  BlogRepository(this._supabase);

  /// Get all posts by author
  Future<List<BlogPost>> getPostsByAuthor(String authorId,
      {String? type, String? status}) async {
    try {
      var query = _supabase.from('blog_posts').select().eq('author_id', authorId);

      if (type != null) {
        query = query.eq('type', type);
      }
      if (status != null) {
        query = query.eq('status', status);
      }

      final response = await query.order('created_at', ascending: false);
      return (response as List).map((j) => BlogPost.fromJson(j)).toList();
    } catch (e) {
      debugPrint('Error fetching posts: $e');
      return [];
    }
  }

  /// Get drafts
  Future<List<BlogPost>> getDrafts(String authorId) async {
    return getPostsByAuthor(authorId, status: 'draft');
  }

  /// Get published posts
  Future<List<BlogPost>> getPublishedPosts(String authorId) async {
    return getPostsByAuthor(authorId, status: 'published');
  }

  /// Create a post
  Future<BlogPost> createPost(BlogPost post) async {
    final response = await _supabase
        .from('blog_posts')
        .insert(post.toJson())
        .select()
        .single();
    return BlogPost.fromJson(response);
  }

  /// Update a post
  Future<BlogPost> updatePost(String id, Map<String, dynamic> updates) async {
    updates['updated_at'] = DateTime.now().toIso8601String();
    final response = await _supabase
        .from('blog_posts')
        .update(updates)
        .eq('id', id)
        .select()
        .single();
    return BlogPost.fromJson(response);
  }

  /// Delete a post
  Future<void> deletePost(String id) async {
    await _supabase.from('blog_posts').delete().eq('id', id);
  }

  /// Publish a draft
  Future<BlogPost> publishPost(String id) async {
    return updatePost(id, {'status': 'published'});
  }

  /// Get post counts
  Future<Map<String, int>> getPostCounts(String authorId) async {
    try {
      final all = await _supabase
          .from('blog_posts')
          .select('id, type, status')
          .eq('author_id', authorId);
      final list = all as List;
      return {
        'total': list.length,
        'posts': list.where((p) => p['type'] == 'post').length,
        'reels': list.where((p) => p['type'] == 'reel').length,
        'drafts': list.where((p) => p['status'] == 'draft').length,
        'published': list.where((p) => p['status'] == 'published').length,
      };
    } catch (e) {
      return {
        'total': 0,
        'posts': 0,
        'reels': 0,
        'drafts': 0,
        'published': 0
      };
    }
  }

  /// Get total views
  Future<int> getTotalViews(String authorId) async {
    try {
      final response = await _supabase
          .from('blog_posts')
          .select('views')
          .eq('author_id', authorId);
      int total = 0;
      for (final row in (response as List)) {
        total += (row['views'] as int?) ?? 0;
      }
      return total;
    } catch (e) {
      return 0;
    }
  }

  /// Save/unsave a post
  Future<void> savePost(String userId, String postId) async {
    await _supabase.from('saved_posts').insert({
      'user_id': userId,
      'post_id': postId,
    });
  }

  Future<void> unsavePost(String userId, String postId) async {
    await _supabase
        .from('saved_posts')
        .delete()
        .eq('user_id', userId)
        .eq('post_id', postId);
  }

  Future<List<BlogPost>> getSavedPosts(String userId) async {
    try {
      final response = await _supabase
          .from('saved_posts')
          .select('post_id, blog_posts(*)')
          .eq('user_id', userId)
          .order('created_at', ascending: false);
      return (response as List)
          .where((r) => r['blog_posts'] != null)
          .map((r) => BlogPost.fromJson(r['blog_posts']))
          .toList();
    } catch (e) {
      debugPrint('Error fetching saved posts: $e');
      return [];
    }
  }

  // ─── NEW: Restaurant-linked queries ───

  /// Get all published posts/reels for a specific restaurant
  Future<List<BlogPost>> getPostsByRestaurant(String restaurantId) async {
    try {
      final response = await _supabase
          .from('blog_posts')
          .select()
          .eq('restaurant_id', restaurantId)
          .eq('status', 'published')
          .order('created_at', ascending: false);
      return (response as List).map((j) => BlogPost.fromJson(j)).toList();
    } catch (e) {
      debugPrint('Error fetching posts by restaurant: $e');
      return [];
    }
  }

  /// Get published posts for a list of restaurant IDs (nearby restaurants)
  Future<List<BlogPost>> getPostsByRestaurantIds(
      List<String> restaurantIds) async {
    if (restaurantIds.isEmpty) return [];
    try {
      final response = await _supabase
          .from('blog_posts')
          .select()
          .inFilter('restaurant_id', restaurantIds)
          .eq('status', 'published')
          .order('created_at', ascending: false)
          .limit(50);
      return (response as List).map((j) => BlogPost.fromJson(j)).toList();
    } catch (e) {
      debugPrint('Error fetching posts by restaurant IDs: $e');
      return [];
    }
  }

  /// Get all published blog posts (global feed)
  Future<List<BlogPost>> getAllPublishedPosts({String? type}) async {
    try {
      var query = _supabase
          .from('blog_posts')
          .select()
          .eq('status', 'published');

      if (type != null) {
        query = query.eq('type', type);
      }

      final response =
          await query.order('created_at', ascending: false).limit(100);
      return (response as List).map((j) => BlogPost.fromJson(j)).toList();
    } catch (e) {
      debugPrint('Error fetching all published posts: $e');
      return [];
    }
  }

  /// Search blog posts by restaurant name or title
  Future<List<BlogPost>> searchBlogPosts(String query) async {
    try {
      final response = await _supabase
          .from('blog_posts')
          .select()
          .eq('status', 'published')
          .or('title.ilike.%$query%,restaurant_name.ilike.%$query%,content.ilike.%$query%')
          .order('created_at', ascending: false)
          .limit(50);
      return (response as List).map((j) => BlogPost.fromJson(j)).toList();
    } catch (e) {
      debugPrint('Error searching blog posts: $e');
      return [];
    }
  }

  /// Get all approved restaurants for dropdown
  Future<List<Map<String, String>>> getRestaurantOptions() async {
    try {
      final response = await _supabase
          .from('restaurants')
          .select('id, name')
          .eq('status', 'approved')
          .order('name');
      return (response as List)
          .map((r) => {
                'id': r['id'] as String,
                'name': r['name'] as String,
              })
          .toList();
    } catch (e) {
      debugPrint('Error fetching restaurant options: $e');
      return [];
    }
  }

  /// Add a comment to a blog post
  Future<void> addComment({
    required String postId,
    required String userId,
    required String content,
  }) async {
    await _supabase.from('blog_comments').insert({
      'post_id': postId,
      'user_id': userId,
      'content': content,
    });
  }

  /// Get comments for a blog post
  Future<List<Map<String, dynamic>>> getComments(String postId) async {
    try {
      final response = await _supabase
          .from('blog_comments')
          .select('*, profiles(display_name)')
          .eq('post_id', postId)
          .order('created_at', ascending: false);
      return (response as List).cast<Map<String, dynamic>>();
    } catch (e) {
      debugPrint('Error fetching comments: $e');
      return [];
    }
  }
}
