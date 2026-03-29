import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:greedy_bites/features/auth/presentation/providers/auth_provider.dart';
import 'package:greedy_bites/features/restaurant/presentation/providers/restaurant_provider.dart';
import 'package:greedy_bites/features/restaurant/presentation/tabs/dashboard_tab.dart';
import 'package:greedy_bites/features/restaurant/presentation/tabs/orders_tab.dart';
import 'package:greedy_bites/features/restaurant/presentation/tabs/menu_tab.dart';
import 'package:greedy_bites/features/restaurant/presentation/tabs/analytics_tab.dart';
import 'package:greedy_bites/features/restaurant/presentation/tabs/profile_tab.dart';
import 'package:greedy_bites/features/restaurant/presentation/register_restaurant_screen.dart';
import 'package:greedy_bites/features/shared/notifications_screen.dart';

class RestaurantShell extends ConsumerStatefulWidget {
  const RestaurantShell({super.key});

  @override
  ConsumerState<RestaurantShell> createState() => _RestaurantShellState();
}

class _RestaurantShellState extends ConsumerState<RestaurantShell> {
  int _currentIndex = 0;

  List<Widget> get _tabs => [
    DashboardTab(onSwitchTab: (i) => setState(() => _currentIndex = i)),
    const OrdersTab(),
    const MenuTab(),
    const AnalyticsTab(),
    const ProfileTab(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(restaurantControllerProvider.notifier).loadRestaurant();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final restaurantState = ref.watch(restaurantControllerProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFFF8F0),
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            restaurantState.isRegistered
                ? Icons.restaurant_menu_rounded
                : Icons.add_business_rounded,
            color: theme.colorScheme.secondary,
          ),
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const RegisterRestaurantScreen(),
              ),
            );
          },
        ),
        title: Text(
          'Restaurant Dashboard',
          style: GoogleFonts.outfit(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.secondary,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.notifications_outlined,
                color: theme.colorScheme.secondary),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const NotificationsScreen()),
              );
            },
          ),
          IconButton(
            icon: Icon(Icons.logout_rounded,
                color: theme.colorScheme.secondary),
            onPressed: () {
              ref.read(authControllerProvider.notifier).clearRole();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Status Banner
          if (restaurantState.isRegistered &&
              restaurantState.restaurant != null)
            _StatusBanner(status: restaurantState.restaurant!.status),
          Expanded(child: _tabs[_currentIndex]),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (i) => setState(() => _currentIndex = i),
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: theme.primaryColor,
          unselectedItemColor: Colors.grey.shade400,
          selectedLabelStyle: GoogleFonts.outfit(
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
          unselectedLabelStyle: GoogleFonts.outfit(fontSize: 12),
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_rounded),
              label: 'Dashboard',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_rounded),
              label: 'Orders',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.restaurant_menu_rounded),
              label: 'Menu',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.analytics_rounded),
              label: 'Analytics',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_rounded),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  final String status;

  const _StatusBanner({required this.status});

  @override
  Widget build(BuildContext context) {
    Color bgColor;
    Color textColor;
    IconData icon;
    String message;

    switch (status) {
      case 'approved':
        bgColor = const Color(0xFFE8F8EF);
        textColor = const Color(0xFF27AE60);
        icon = Icons.check_circle_rounded;
        message = 'Your restaurant is approved and live!';
        break;
      case 'rejected':
        bgColor = const Color(0xFFFFE8E5);
        textColor = Colors.red.shade400;
        icon = Icons.cancel_rounded;
        message = 'Registration was rejected. Please contact support.';
        break;
      default:
        bgColor = const Color(0xFFFFF8E1);
        textColor = const Color(0xFFF39C12);
        icon = Icons.hourglass_top_rounded;
        message = 'Registration pending admin approval...';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: bgColor,
      child: Row(
        children: [
          Icon(icon, color: textColor, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
