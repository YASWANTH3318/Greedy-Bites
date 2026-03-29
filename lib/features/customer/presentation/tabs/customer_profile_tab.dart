import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:greedy_bites/features/auth/presentation/providers/auth_provider.dart';
import 'package:greedy_bites/features/shared/edit_profile_screen.dart';
import 'package:greedy_bites/features/shared/help_screen.dart';
import 'package:greedy_bites/features/shared/notifications_screen.dart';
import 'package:greedy_bites/features/customer/presentation/providers/customer_provider.dart';

class CustomerProfileTab extends ConsumerStatefulWidget {
  const CustomerProfileTab({super.key});

  @override
  ConsumerState<CustomerProfileTab> createState() =>
      _CustomerProfileTabState();
}

class _CustomerProfileTabState extends ConsumerState<CustomerProfileTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final userId = ref.read(authControllerProvider).user?.id;
      if (userId != null) {
        ref
            .read(reservationControllerProvider.notifier)
            .loadReservations(userId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authState = ref.watch(authControllerProvider);
    final reservationState = ref.watch(reservationControllerProvider);
    final email = authState.user?.email ?? '';
    final userName = authState.displayName ?? (email.isNotEmpty ? email.split('@').first.toUpperCase() : 'USER');
    final totalReservations = reservationState.reservations.length;
    final confirmedReservations = reservationState.reservations
        .where((r) => r.status == 'confirmed' || r.status == 'completed')
        .length;
    double totalSpent = 0;
    for (final r in reservationState.reservations) {
      if (r.status == 'confirmed' || r.status == 'completed') {
        totalSpent += r.payableAmount;
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 16),

          // Avatar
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

          // Stats
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _ProfileStat(
                  value: '$totalReservations', label: 'Bookings'),
              _ProfileStat(
                  value: '$confirmedReservations', label: 'Confirmed'),
              _ProfileStat(
                  value: '₹${totalSpent.toStringAsFixed(0)}', label: 'Spent'),
            ],
          ),
          const SizedBox(height: 28),

          // Menu Items
          _MenuItem(
            icon: Icons.edit_rounded,
            label: 'Edit Profile',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (_) => const EditProfileScreen()),
              );
            },
          ),
          _MenuItem(
            icon: Icons.location_on_rounded,
            label: 'Manage Location',
            onTap: () async {
              await ref
                  .read(customerControllerProvider.notifier)
                  .refreshLocation();
              if (mounted) {
                final state = ref.read(customerControllerProvider);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(state.locationEnabled
                        ? 'Location updated!'
                        : 'Could not get location. Please enable GPS.'),
                    backgroundColor: state.locationEnabled
                        ? const Color(0xFF27AE60)
                        : Colors.red,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
          ),
          _MenuItem(
            icon: Icons.notifications_rounded,
            label: 'Notifications',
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
                      style:
                          GoogleFonts.outfit(fontWeight: FontWeight.bold)),
                  content: Text('Are you sure you want to sign out?',
                      style: GoogleFonts.outfit()),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: Text('Cancel',
                          style:
                              GoogleFonts.outfit(color: Colors.grey)),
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
    final color =
        isDestructive ? Colors.red.shade400 : Colors.grey.shade600;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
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
            ? Icon(Icons.chevron_right_rounded,
                color: Colors.grey.shade400)
            : null,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14)),
        onTap: onTap,
      ),
    );
  }
}
