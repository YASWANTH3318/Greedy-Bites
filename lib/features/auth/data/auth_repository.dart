import 'package:supabase_flutter/supabase_flutter.dart';

class AuthRepository {
  final SupabaseClient _supabase;

  AuthRepository(this._supabase);

  // Get current session
  Session? get currentSession => _supabase.auth.currentSession;

  // Get current user
  User? get currentUser => _supabase.auth.currentUser;

  // Stream of auth state changes
  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;

  // Sign In
  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    // We let the exception propagate so the controller can handle specific error messages
    return await _supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  // Sign Up
  Future<AuthResponse> signUp({
    required String email,
    required String password,
  }) async {
    return await _supabase.auth.signUp(
      email: email,
      password: password,
    );
  }

  // Sign Out
  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }

  // Get User Role from Profile
  Future<String?> getUserRole(String userId) async {
    try {
      final response = await _supabase
          .from('profiles')
          .select('role')
          .eq('id', userId)
          .maybeSingle(); // Use maybeSingle() to avoid confusing "Row not found" for empty results
      
      if (response == null) return null;
      return response['role'] as String?;
    } catch (e) {
      // Log error internally if needed
      print('Error fetching role: $e');
      return null;
    }
  }

  // Update User Role
  Future<void> updateUserRole(String userId, String? role) async {
    try {
      // First try to update only the role column
      final existing = await _supabase
          .from('profiles')
          .select('id')
          .eq('id', userId)
          .maybeSingle();

      if (existing != null) {
        // Row exists — just update role
        await _supabase.from('profiles').update({
          'role': role,
          'updated_at': DateTime.now().toIso8601String(),
        }).eq('id', userId);
      } else {
        // Row doesn't exist — insert it
        await _supabase.from('profiles').insert({
          'id': userId,
          'role': role,
          'updated_at': DateTime.now().toIso8601String(),
        });
      }
      print('[REPO] updateUserRole SUCCESS: role=$role');
    } catch (e) {
      print('[REPO] updateUserRole ERROR: $e');
      rethrow;
    }
  }

  // Get User Profile
  Future<Map<String, dynamic>?> getProfile(String userId) async {
    try {
      final response = await _supabase
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();
      return response;
    } catch (e) {
      print('Error fetching profile: $e');
      return null;
    }
  }

  // Update User Profile (display_name, bio, phone, avatar_url)
  Future<void> updateProfile(String userId, Map<String, dynamic> data) async {
    data['updated_at'] = DateTime.now().toIso8601String();
    await _supabase.from('profiles').upsert({
      'id': userId,
      ...data,
    });
  }

  // Get Notifications
  Future<List<Map<String, dynamic>>> getNotifications(String userId) async {
    try {
      final response = await _supabase
          .from('notifications')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(50);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching notifications: $e');
      return [];
    }
  }

  // Mark notification as read
  Future<void> markNotificationRead(String notificationId) async {
    await _supabase
        .from('notifications')
        .update({'is_read': true})
        .eq('id', notificationId);
  }

  // Mark all notifications as read
  Future<void> markAllNotificationsRead(String userId) async {
    await _supabase
        .from('notifications')
        .update({'is_read': true})
        .eq('user_id', userId)
        .eq('is_read', false);
  }

  // Create a notification for any user
  Future<void> createNotification({
    required String userId,
    required String title,
    required String message,
    String type = 'general',
  }) async {
    try {
      await _supabase.from('notifications').insert({
        'user_id': userId,
        'title': title,
        'message': message,
        'type': type,
        'is_read': false,
      });
    } catch (e) {
      print('Error creating notification: $e');
    }
  }
}
