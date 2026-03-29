import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:greedy_bites/features/auth/presentation/providers/auth_provider.dart';
import 'package:greedy_bites/features/blogger/data/blog_repository.dart';
import 'package:greedy_bites/features/blogger/data/models/blog_post.dart';

import 'package:greedy_bites/core/providers/core_providers.dart';

// Repository provider
final blogRepositoryProvider = Provider<BlogRepository>((ref) {
  final supabase = ref.watch(supabaseClientProvider);
  return BlogRepository(supabase);
});

// Blog state
class BlogState {
  final List<BlogPost> allPosts;
  final List<BlogPost> reels;
  final List<BlogPost> drafts;
  final List<BlogPost> savedPosts;
  final Map<String, int> counts;
  final int totalViews;
  final bool isLoading;
  final String? error;

  BlogState({
    this.allPosts = const [],
    this.reels = const [],
    this.drafts = const [],
    this.savedPosts = const [],
    this.counts = const {},
    this.totalViews = 0,
    this.isLoading = false,
    this.error,
  });

  BlogState copyWith({
    List<BlogPost>? allPosts,
    List<BlogPost>? reels,
    List<BlogPost>? drafts,
    List<BlogPost>? savedPosts,
    Map<String, int>? counts,
    int? totalViews,
    bool? isLoading,
    String? error,
  }) {
    return BlogState(
      allPosts: allPosts ?? this.allPosts,
      reels: reels ?? this.reels,
      drafts: drafts ?? this.drafts,
      savedPosts: savedPosts ?? this.savedPosts,
      counts: counts ?? this.counts,
      totalViews: totalViews ?? this.totalViews,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

// Blog Controller
final blogControllerProvider =
    NotifierProvider<BlogController, BlogState>(() => BlogController());

class BlogController extends Notifier<BlogState> {
  late final BlogRepository _repository;

  @override
  BlogState build() {
    _repository = ref.watch(blogRepositoryProvider);
    return BlogState();
  }

  Future<void> loadAllData(String authorId) async {
    state = state.copyWith(isLoading: true);
    try {
      final results = await Future.wait([
        _repository.getPostsByAuthor(authorId),
        _repository.getPostsByAuthor(authorId, type: 'reel'),
        _repository.getDrafts(authorId),
        _repository.getPostCounts(authorId),
        _repository.getTotalViews(authorId),
        _repository.getSavedPosts(authorId),
      ]);

      state = state.copyWith(
        allPosts: results[0] as List<BlogPost>,
        reels: results[1] as List<BlogPost>,
        drafts: results[2] as List<BlogPost>,
        counts: results[3] as Map<String, int>,
        totalViews: results[4] as int,
        savedPosts: results[5] as List<BlogPost>,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<bool> createPost(BlogPost post) async {
    try {
      await _repository.createPost(post);
      await loadAllData(post.authorId);
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<bool> updatePost(String id, Map<String, dynamic> updates, String authorId) async {
    try {
      await _repository.updatePost(id, updates);
      await loadAllData(authorId);
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<bool> deletePost(String id, String authorId) async {
    try {
      await _repository.deletePost(id);
      await loadAllData(authorId);
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<bool> publishPost(String id, String authorId) async {
    try {
      await _repository.publishPost(id);
      await loadAllData(authorId);
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }
}
