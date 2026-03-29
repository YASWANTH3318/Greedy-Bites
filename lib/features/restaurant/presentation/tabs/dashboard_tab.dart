import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:greedy_bites/features/auth/presentation/providers/auth_provider.dart';
import 'package:greedy_bites/features/restaurant/presentation/providers/restaurant_provider.dart';
import 'package:greedy_bites/features/restaurant/presentation/recent_activity_screen.dart';
import 'package:greedy_bites/features/customer/data/models/reservation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DashboardTab extends ConsumerStatefulWidget {
  final void Function(int)? onSwitchTab;

  const DashboardTab({super.key, this.onSwitchTab});

  @override
  ConsumerState<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends ConsumerState<DashboardTab> {
  bool _isLoading = true;
  int _totalOrders = 0;
  double _totalRevenue = 0;
  int _uniqueCustomers = 0;
  int _pendingOrders = 0;
  int _confirmedOrders = 0;
  int _completedOrders = 0;
  List<Reservation> _recentReservations = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadStats());
  }

  Future<void> _loadStats() async {
    final restId = ref.read(restaurantControllerProvider).restaurant?.id;
    if (restId == null) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      // Run stats query and activity query in parallel
      final results = await Future.wait([
        // Query 1: Data for stats (only needed columns, no limit)
        Supabase.instance.client
            .from('reservations')
            .select('status, guests, special_requests, user_id')
            .eq('restaurant_id', restId),
        
        // Query 2: Data for recent activity (full data, with limit)
        Supabase.instance.client
            .from('reservations')
            .select('*, profiles:user_id(display_name)')
            .eq('restaurant_id', restId)
            .order('created_at', ascending: false)
            .limit(10),
      ]);

      final statsData = results[0] as List;
      final activityData = results[1] as List;

      final List<Reservation> activityReservations = [];
      for (var row in activityData) {
        activityReservations.add(Reservation.fromJson(row));
      }

      // Calculate stats using the lightweight data
      int totalOrders = statsData.length;
      double revenue = 0;
      int pending = 0;
      int confirmed = 0;
      int completed = 0;
      final uniqueUserIds = <String>{};

      for (var row in statsData) {
        final status = row['status'] as String;
        final userId = row['user_id'] as String;
        uniqueUserIds.add(userId);

        if (status == 'pending') pending++;
        if (status == 'confirmed') confirmed++;
        if (status == 'completed') completed++;

        if (status == 'confirmed' || status == 'completed') {
          // Calculate payableAmount manually for speed using the row data
          final guests = (row['guests'] as int?) ?? 2;
          final specialRequests = row['special_requests'] as String?;
          
          double amount = guests * 15.0;
          if (specialRequests != null && specialRequests.contains('Advance paid:')) {
            final match = RegExp(r'Advance paid: ₹(\d+)').firstMatch(specialRequests);
            if (match != null) {
              amount += double.tryParse(match.group(1)!) ?? 0;
            }
          }
          revenue += amount;
        }
      }

      setState(() {
        _totalOrders = totalOrders;
        _totalRevenue = revenue;
        _uniqueCustomers = uniqueUserIds.length;
        _pendingOrders = pending;
        _confirmedOrders = confirmed;
        _completedOrders = completed;
        _recentReservations = activityReservations;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading dashboard stats: $e');
      setState(() => _isLoading = false);
    }
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  String _formatTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authState = ref.watch(authControllerProvider);
    final userName = authState.displayName ?? 
        authState.user?.email?.split('@').first.toUpperCase() ?? 'USER';

    return RefreshIndicator(
      onRefresh: _loadStats,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Greeting
            Text(
              _getGreeting(),
              style: GoogleFonts.outfit(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              userName,
              style: GoogleFonts.outfit(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.secondary,
              ),
            ),
            const SizedBox(height: 24),

            if (_isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(40),
                  child: CircularProgressIndicator(),
                ),
              )
            else ...[
              // Stats Grid
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      icon: Icons.receipt_long_rounded,
                      iconColor: const Color(0xFF4A90D9),
                      iconBg: const Color(0xFFE3F0FF),
                      label: 'Total Orders',
                      value: '$_totalOrders',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      icon: Icons.attach_money_rounded,
                      iconColor: const Color(0xFF27AE60),
                      iconBg: const Color(0xFFE8F8EF),
                      label: 'Revenue',
                      value: '₹${_totalRevenue.toStringAsFixed(0)}',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      icon: Icons.people_rounded,
                      iconColor: const Color(0xFF9B59B6),
                      iconBg: const Color(0xFFF3E8FF),
                      label: 'Customers',
                      value: '$_uniqueCustomers',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      icon: Icons.hourglass_top_rounded,
                      iconColor: const Color(0xFFF39C12),
                      iconBg: const Color(0xFFFFF8E1),
                      label: 'Pending',
                      value: '$_pendingOrders',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      icon: Icons.check_circle_outline_rounded,
                      iconColor: const Color(0xFF2B70C9),
                      iconBg: const Color(0xFFE3F0FF),
                      label: 'Confirmed',
                      value: '$_confirmedOrders',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      icon: Icons.done_all_rounded,
                      iconColor: const Color(0xFF27AE60),
                      iconBg: const Color(0xFFE8F8EF),
                      label: 'Completed',
                      value: '$_completedOrders',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // Management Section
              Text(
                'Management',
                style: GoogleFonts.outfit(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.secondary,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _ManagementCard(
                      icon: Icons.history_rounded,
                      iconColor: const Color(0xFFE74C3C),
                      iconBg: const Color(0xFFFFE8E5),
                      label: 'Activity',
                      sublabel: 'Recent updates',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const RecentActivityScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ManagementCard(
                      icon: Icons.receipt_long_rounded,
                      iconColor: const Color(0xFF4A90D9),
                      iconBg: const Color(0xFFE3F0FF),
                      label: 'Orders',
                      sublabel: '$_totalOrders bookings',
                      onTap: () {
                        if (widget.onSwitchTab != null) widget.onSwitchTab!(1);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ManagementCard(
                      icon: Icons.analytics_rounded,
                      iconColor: const Color(0xFF27AE60),
                      iconBg: const Color(0xFFE8F8EF),
                      label: 'Analytics',
                      sublabel: 'View stats',
                      onTap: () {
                        if (widget.onSwitchTab != null) widget.onSwitchTab!(3);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _ManagementCard(
                      icon: Icons.table_restaurant_rounded,
                      iconColor: const Color(0xFF3498DB),
                      iconBg: const Color(0xFFE3F0FF),
                      label: 'Menu',
                      sublabel: 'Manage menu',
                      onTap: () {
                        if (widget.onSwitchTab != null) widget.onSwitchTab!(2);
                      },
                    ),
                  ),
                  const Spacer(flex: 2),
                ],
              ),
              const SizedBox(height: 32),

              // Recent Activity
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Recent Activity',
                    style: GoogleFonts.outfit(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.secondary,
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const RecentActivityScreen(),
                        ),
                      );
                    },
                    child: Text(
                      'View All',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: theme.primaryColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              if (_recentReservations.isEmpty)
                _ActivityItem(
                  icon: Icons.info_outline_rounded,
                  iconColor: const Color(0xFF4A90D9),
                  iconBg: const Color(0xFFE3F0FF),
                  title: 'No Activity Yet',
                  subtitle: 'New bookings will appear here',
                  tag: 'INFO',
                  tagColor: const Color(0xFFE3F0FF),
                  tagTextColor: const Color(0xFF4A90D9),
                  time: 'Just now',
                )
              else
                ...(_recentReservations.map((r) {
                  IconData icon;
                  Color iconColor;
                  Color iconBg;
                  String title;
                  String subtitle;
                  String tag;
                  Color tagColor;
                  Color tagTextColor;

                  switch (r.status) {
                    case 'pending':
                      icon = Icons.hourglass_top_rounded;
                      iconColor = const Color(0xFFF39C12);
                      iconBg = const Color(0xFFFFF8E1);
                      title = 'New Booking';
                      subtitle =
                          '${r.guests} guests on ${r.date} at ${r.time}';
                      tag = 'PENDING';
                      tagColor = const Color(0xFFFFF8E1);
                      tagTextColor = const Color(0xFFF39C12);
                      break;
                    case 'accepted':
                      icon = Icons.check_rounded;
                      iconColor = Colors.blue.shade700;
                      iconBg = Colors.blue.shade50;
                      title = 'Booking Accepted';
                      subtitle =
                          'Waiting for payment • ₹${r.payableAmount.toStringAsFixed(0)}';
                      tag = 'ACCEPTED';
                      tagColor = Colors.blue.shade50;
                      tagTextColor = Colors.blue.shade700;
                      break;
                    case 'confirmed':
                      icon = Icons.payment_rounded;
                      iconColor = const Color(0xFF27AE60);
                      iconBg = const Color(0xFFE8F8EF);
                      title = 'Payment Received';
                      subtitle =
                          '₹${r.payableAmount.toStringAsFixed(0)} • ${r.guests} guests on ${r.date}';
                      tag = 'PAID';
                      tagColor = const Color(0xFFE8F8EF);
                      tagTextColor = const Color(0xFF27AE60);
                      break;
                    case 'completed':
                      icon = Icons.done_all_rounded;
                      iconColor = const Color(0xFF27AE60);
                      iconBg = const Color(0xFFE8F8EF);
                      title = 'Visit Completed';
                      subtitle =
                          '₹${r.payableAmount.toStringAsFixed(0)} • ${r.guests} guests';
                      tag = 'DONE';
                      tagColor = const Color(0xFFE8F8EF);
                      tagTextColor = const Color(0xFF27AE60);
                      break;
                    case 'cancelled':
                      icon = Icons.cancel_rounded;
                      iconColor = Colors.red.shade400;
                      iconBg = const Color(0xFFFFE8E5);
                      title = 'Booking Cancelled';
                      subtitle = '${r.guests} guests on ${r.date}';
                      tag = 'CANCELLED';
                      tagColor = const Color(0xFFFFE8E5);
                      tagTextColor = Colors.red.shade400;
                      break;
                    default:
                      icon = Icons.receipt_long_rounded;
                      iconColor = Colors.grey;
                      iconBg = Colors.grey.shade100;
                      title = 'Booking';
                      subtitle = '${r.guests} guests on ${r.date}';
                      tag = r.status.toUpperCase();
                      tagColor = Colors.grey.shade100;
                      tagTextColor = Colors.grey;
                  }

                  return _ActivityItem(
                    icon: icon,
                    iconColor: iconColor,
                    iconBg: iconBg,
                    title: title,
                    subtitle: subtitle,
                    tag: tag,
                    tagColor: tagColor,
                    tagTextColor: tagTextColor,
                    time: r.createdAt != null
                        ? _formatTime(r.createdAt!)
                        : '',
                  );
                })),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String label;
  final String value;

  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(height: 12),
          Text(
            label,
            style: GoogleFonts.outfit(
              fontSize: 13,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.outfit(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.secondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ManagementCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String label;
  final String sublabel;
  final VoidCallback onTap;

  const _ManagementCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.label,
    required this.sublabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.secondary,
              ),
            ),
            Text(
              sublabel,
              style: GoogleFonts.outfit(
                fontSize: 11,
                color: Colors.grey.shade500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityItem extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final String tag;
  final Color tagColor;
  final Color tagTextColor;
  final String time;

  const _ActivityItem({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.tag,
    required this.tagColor,
    required this.tagTextColor,
    required this.time,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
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
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: GoogleFonts.outfit(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.secondary,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: tagColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        tag,
                        style: GoogleFonts.outfit(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: tagTextColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    color: Colors.grey.shade500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  time,
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    color: Colors.grey.shade400,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
