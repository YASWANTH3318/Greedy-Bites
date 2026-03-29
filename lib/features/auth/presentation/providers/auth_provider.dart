import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:greedy_bites/core/constants/env.dart';
import 'package:greedy_bites/features/auth/data/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Provider for Supabase Client
final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});

// Provider for AuthRepository
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final supabase = ref.watch(supabaseClientProvider);
  return AuthRepository(supabase);
});

class AppAuthState {
  final User? user;
  final String? role;
  final String? displayName;
  final bool isLoading;
  final String? error;
  final bool roleIsLocked; // true if user already has a saved role in DB

  AppAuthState({
    this.user,
    this.role,
    this.displayName,
    this.isLoading = false,
    this.error,
    this.roleIsLocked = false,
  });

  bool get isAuthenticated => user != null;

  bool get isAdmin =>
      user?.email?.toLowerCase() == Env.adminEmail.toLowerCase();

  /// Custom copyWith that supports explicitly setting role to null
  /// Use clearRole: true to explicitly set role to null
  AppAuthState copyWith({
    User? user,
    String? role,
    String? displayName,
    bool clearRole = false,
    bool? isLoading,
    String? error,
    bool clearError = false,
    bool? roleIsLocked,
  }) {
    return AppAuthState(
      user: user ?? this.user,
      role: clearRole ? null : (role ?? this.role),
      displayName: displayName ?? this.displayName,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      roleIsLocked: roleIsLocked ?? this.roleIsLocked,
    );
  }
}

// Auth Controller Provider using Notifier (Riverpod 2.0+)
final authControllerProvider = NotifierProvider<AuthController, AppAuthState>(() {
  return AuthController();
});

class AuthController extends Notifier<AppAuthState> {
  late final AuthRepository _authRepository;

  @override
  AppAuthState build() {
    _authRepository = ref.watch(authRepositoryProvider);
    final currentUser = _authRepository.currentUser;
    return AppAuthState(
      user: currentUser,
      isLoading: currentUser != null,
    );
  }

  Future<void> checkSession() async {
    final user = _authRepository.currentUser;
    print('[AUTH] checkSession called, user=${user?.email}');
    if (user != null) {
      if (state.role != null) {
        print('[AUTH] checkSession: already has role=${state.role}');
        return;
      }

      state = state.copyWith(isLoading: true);
      try {
        final profile = await _authRepository.getProfile(user.id);
        final role = profile?['role'] as String?;
        final displayName = profile?['display_name'] as String?;
        final isAdminUser =
            user.email?.toLowerCase() == Env.adminEmail.toLowerCase();

        if (role != null && !isAdminUser) {
          // Non-admin user already has a locked role — go straight to dashboard
          state = state.copyWith(
            user: user,
            role: role,
            displayName: displayName,
            isLoading: false,
            roleIsLocked: true,
          );
          print('[AUTH] checkSession: locked role=$role for non-admin');
        } else if (isAdminUser) {
          // Admin user: always show role selection (they can pick any role)
          state = state.copyWith(
            user: user,
            displayName: displayName,
            isLoading: false,
            clearRole: true,
            roleIsLocked: false,
          );
        } else {
          // New user with no role — go to role selection
          state = state.copyWith(
            user: user,
            displayName: displayName,
            isLoading: false,
            clearRole: true,
            roleIsLocked: false,
          );
        }
      } catch (e) {
        print('[AUTH] checkSession ERROR: $e');
        state = state.copyWith(isLoading: false, error: 'Failed to load profile');
      }
    }
  }

  Future<void> signIn(String email, String password) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final response = await _authRepository.signIn(email: email, password: password);
      final user = response.user;
      if (user != null) {
        final isAdminUser =
            email.toLowerCase() == Env.adminEmail.toLowerCase();

        // Check if user already has a saved role
        final profile = await _authRepository.getProfile(user.id);
        final savedRole = profile?['role'] as String?;
        final displayName = profile?['display_name'] as String?;

        if (savedRole != null && !isAdminUser) {
          // Non-admin with existing role → go straight to their dashboard (locked)
          state = AppAuthState(
            user: user,
            role: savedRole,
            displayName: displayName,
            isLoading: false,
            roleIsLocked: true,
          );
        } else {
          // Admin or new user → role selection
          state = AppAuthState(
            user: user,
            role: null,
            displayName: displayName,
            isLoading: false,
            roleIsLocked: false,
          );
        }
      } else {
        state = state.copyWith(isLoading: false, error: 'Sign in failed');
      }
    } on AuthException catch (e) {
      String errorMessage = e.message;
      if (e.message.contains('Invalid login credentials')) {
        errorMessage = 'Invalid email or password. Please check your credentials.';
      }
      state = state.copyWith(isLoading: false, error: errorMessage);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> signUp(String email, String password) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final response = await _authRepository.signUp(email: email, password: password);
      // New user → role selection
      state = AppAuthState(
        user: response.user,
        role: null,
        isLoading: false,
        roleIsLocked: false,
      );
    } on AuthException catch (e) {
      String errorMessage = e.message;
      if (e.message.contains('User already registered')) {
        errorMessage = 'This email is already registered. Please login instead.';
      }
      state = state.copyWith(isLoading: false, error: errorMessage);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> signOut() async {
    state = state.copyWith(isLoading: true);
    await _authRepository.signOut();
    state = AppAuthState(); // Reset state fully
  }

  Future<void> setRole(String role) async {
    final user = state.user;
    if (user != null) {
      state = state.copyWith(isLoading: true);
      try {
        print('[AUTH] setRole: setting role=$role for user=${user.email}');
        await _authRepository.updateUserRole(user.id, role);
        state = state.copyWith(
          role: role,
          isLoading: false,
          roleIsLocked: !state.isAdmin, // Lock role for non-admin
        );
        print('[AUTH] setRole: SUCCESS, state.role=${state.role}');
      } catch (e) {
        print('[AUTH] setRole ERROR: $e');
        state = state.copyWith(isLoading: false, error: e.toString());
      }
    } else {
      print('[AUTH] setRole: user is null!');
    }
  }

  /// Clear role — only for admin (to switch roles)
  Future<void> clearRole() async {
    final user = state.user;
    if (user != null) {
      if (state.isAdmin) {
        // Admin: just clear locally, don't clear in DB
        state = AppAuthState(
          user: state.user,
          role: null,
          isLoading: false,
          roleIsLocked: false,
        );
      } else {
        // Non-admin: sign out entirely (they can't switch roles)
        await signOut();
      }
    }
  }

  Future<void> updateProfile(Map<String, dynamic> data) async {
    final user = state.user;
    if (user != null) {
      state = state.copyWith(isLoading: true);
      try {
        await _authRepository.updateProfile(user.id, data);
        if (data.containsKey('display_name')) {
          state = state.copyWith(
            displayName: data['display_name'] as String?,
            isLoading: false,
          );
        } else {
          state = state.copyWith(isLoading: false);
        }
      } catch (e) {
        state = state.copyWith(isLoading: false, error: e.toString());
        rethrow;
      }
    }
  }
}
