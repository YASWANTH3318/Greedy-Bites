import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:greedy_bites/core/constants/env.dart';
import 'package:greedy_bites/core/services/session_service.dart';
import 'package:greedy_bites/core/theme/app_theme.dart';
import 'package:greedy_bites/features/auth/presentation/login_screen.dart';
import 'package:greedy_bites/features/auth/presentation/providers/auth_provider.dart';
import 'package:greedy_bites/features/auth/presentation/role_selection_screen.dart';
import 'package:greedy_bites/features/shared/role_placeholders.dart';
import 'package:greedy_bites/features/customer/presentation/customer_shell.dart';
import 'package:greedy_bites/features/restaurant/presentation/restaurant_shell.dart';
import 'package:greedy_bites/features/blogger/presentation/blogger_shell.dart';
import 'package:greedy_bites/features/admin/presentation/admin_dashboard.dart';
import 'package:supabase_flutter/supabase_flutter.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: Env.supabaseUrl,
    anonKey: Env.supabaseAnonKey,
  );

  runApp(const ProviderScope(child: GreedyBitesApp()));
}

// Global Provider for Router
final routerProvider = Provider<GoRouter>((ref) {
  // We use significant Listenable to refresh the router
  // We do NOT watch the whole auth state to avoid rebuilding the GoRouter itself
  final authNotifier = ref.read(authControllerProvider.notifier);
  
  return GoRouter(
    initialLocation: '/login',
    // We combine Supabase auth state changes and our internal AuthController state changes if needed
    // But primarily our AuthController handles the state of "user + role"
    refreshListenable: AuthNotifierListenable(ref), 
    redirect: (context, state) {
      final authState = ref.read(authControllerProvider);
      final isLoggedIn = authState.isAuthenticated;
      final role = authState.role;
      final isLoading = authState.isLoading;

      final isLoggingIn = state.uri.toString() == '/login';
      final isSelectingRole = state.uri.toString() == '/role-selection';

      print('[ROUTER] redirect: path=${state.uri}, loggedIn=$isLoggedIn, role=$role, loading=$isLoading, error=${authState.error}');

      // 1. If Loading, stay put or show loading (effectively do nothing if we are already in a valid place, or maybe we need a splash)
  
      if (!isLoggedIn) {
        return '/login';
      }

      // 2. Logged in but checking role (or role is null)
      if (isLoggedIn && role == null) {
        // If we are currently loading (checking session), we shouldn't redirect to role selection yet.
        // We wait for the check to complete.
        if (isLoading) return null; 
        
        // If execution finished and role is still null -> Role Selection
        if (isSelectingRole) return null;
        return '/role-selection';
      }

      // 3. Logged in and has Role
      if (isLoggedIn && role != null) {
        print('[ROUTER] User has role=$role, redirecting to dashboard');
        // If trying to go to login or role selection, redirect to dashboard
        if (isLoggingIn || isSelectingRole) {
           if (role == 'customer') return '/customer';
           if (role == 'blogger') return '/blogger';
           if (role == 'restaurant_owner') return '/restaurant';
           if (role == 'admin') return '/admin';
        }
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/role-selection',
        builder: (context, state) => const RoleSelectionScreen(),
      ),
      GoRoute(
        path: '/blogger',
        builder: (context, state) => const BloggerShell(),
      ),
      GoRoute(
        path: '/customer',
        builder: (context, state) => const CustomerShell(),
      ),
      GoRoute(
        path: '/restaurant',
        builder: (context, state) => const RestaurantShell(),
      ),
      GoRoute(
        path: '/admin',
        builder: (context, state) => const AdminDashboard(),
      ),
    ],
  );
});

// A Listenable that notifies when AuthController state changes
class AuthNotifierListenable extends ChangeNotifier {
  final Ref ref;
  late final ProviderSubscription _subscription;

  AuthNotifierListenable(this.ref) {
    _subscription = ref.listen<AppAuthState>(authControllerProvider, (_, __) {
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _subscription.close();
    super.dispose();
  }
}

class GreedyBitesApp extends ConsumerStatefulWidget {
  const GreedyBitesApp({super.key});

  @override
  ConsumerState<GreedyBitesApp> createState() => _GreedyBitesAppState();
}

class _GreedyBitesAppState extends ConsumerState<GreedyBitesApp> {

  @override
  Widget build(BuildContext context) {

    final router = ref.watch(routerProvider);

    return AppLifecycleObserver(
      child: MaterialApp.router(
        title: 'Greedy Bites',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        routerConfig: router,
        builder: (context, child) {
          return AppStartupHandler(child: child!);
        },
      ),
    );
  }
}

class AppLifecycleObserver extends ConsumerStatefulWidget {
  final Widget child;
  const AppLifecycleObserver({super.key, required this.child});

  @override
  ConsumerState<AppLifecycleObserver> createState() => _AppLifecycleObserverState();
}

class _AppLifecycleObserverState extends ConsumerState<AppLifecycleObserver> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.paused) {
      SessionService.recordPauseTime();
    } else if (state == AppLifecycleState.resumed) {
      _checkSessionTimeout();
    }
  }

  Future<void> _checkSessionTimeout() async {
    final isExpired = await SessionService.isSessionExpired();
    if (isExpired) {
      // Session expired, sign out
      // We also clear the pause time so we don't loop or trigger again immediately
      await SessionService.clearPauseTime();
      if (mounted) {
         ref.read(authControllerProvider.notifier).signOut();
      }
    } else {
       // Not expired, clear the pause time as we are back in foreground
       await SessionService.clearPauseTime();
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}

class AppStartupHandler extends ConsumerStatefulWidget {
  final Widget child;
  const AppStartupHandler({super.key, required this.child});

  @override
  ConsumerState<AppStartupHandler> createState() => _AppStartupHandlerState();
}

class _AppStartupHandlerState extends ConsumerState<AppStartupHandler> {
  @override
  void initState() {
    super.initState();
    // On a fresh cold launch (app opened from scratch or after being killed),
    // we ALWAYS clear any stale pause-time record and simply validate the
    // Supabase session. Signing out here is wrong because the app may have
    // been killed by the OS (not backgrounded by the user), and the stored
    // pause timestamp would be arbitrarily old — causing an immediate logout
    // every time the app is opened.
    //
    // The 2-minute idle timeout is only meant for the background→foreground
    // resume flow, which is handled by AppLifecycleObserver below.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await SessionService.clearPauseTime(); // clear any stale timestamp
      ref.read(authControllerProvider.notifier).checkSession();
    });
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
