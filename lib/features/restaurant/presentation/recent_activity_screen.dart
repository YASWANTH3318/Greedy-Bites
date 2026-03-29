import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:greedy_bites/features/restaurant/presentation/providers/restaurant_provider.dart';
import 'package:greedy_bites/features/customer/data/models/reservation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RecentActivityScreen extends ConsumerStatefulWidget {
  const RecentActivityScreen({super.key});

  @override
  ConsumerState<RecentActivityScreen> createState() =>
      _RecentActivityScreenState();
}

class _RecentActivityScreenState extends ConsumerState<RecentActivityScreen> {
  bool _isLoading = true;
  List<_ActivityData> _activities = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadActivity());
  }

  Future<void> _loadActivity() async {
    final restId = ref.read(restaurantControllerProvider).restaurant?.id;
    if (restId == null) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      final response = await Supabase.instance.client
          .from('reservations')
          .select('*, profiles:user_id(display_name)')
          .eq('restaurant_id', restId)
          .order('created_at', ascending: false)
          .limit(20);

      final List<_ActivityData> activities = [];
      for (var row in (response as List)) {
        final res = Reservation.fromJson(row);
        String customerName = 'Customer';
        if (row['profiles'] != null && row['profiles'] is Map) {
          customerName =
              (row['profiles']['display_name'] as String?) ?? 'Customer';
        }

        activities.add(_ActivityData.fromReservation(res, customerName));
      }

      setState(() {
        _activities = activities;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading activity: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFFF8F0),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded,
              color: theme.colorScheme.secondary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Recent Activity',
          style: GoogleFonts.outfit(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.secondary,
          ),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _activities.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.history_rounded,
                          size: 64, color: Colors.grey.shade300),
                      const SizedBox(height: 16),
                      Text(
                        'No activity yet',
                        style: GoogleFonts.outfit(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade400,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Bookings and events will appear here',
                        style: GoogleFonts.outfit(
                          fontSize: 14,
                          color: Colors.grey.shade400,
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadActivity,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _activities.length,
                    itemBuilder: (context, index) {
                      final a = _activities[index];
                      return _ActivityItemWidget(
                        icon: a.icon,
                        iconColor: a.iconColor,
                        iconBg: a.iconBg,
                        title: a.title,
                        subtitle: a.subtitle,
                        tag: a.tag,
                        tagColor: a.tagColor,
                        tagTextColor: a.tagTextColor,
                        time: a.time,
                      );
                    },
                  ),
                ),
    );
  }
}

// Data class to hold activity info
class _ActivityData {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final String tag;
  final Color tagColor;
  final Color tagTextColor;
  final String time;

  _ActivityData({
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

  factory _ActivityData.fromReservation(
      Reservation r, String customerName) {
    String timeStr = '';
    if (r.createdAt != null) {
      final diff = DateTime.now().difference(r.createdAt!);
      if (diff.inMinutes < 1) {
        timeStr = 'Just now';
      } else if (diff.inMinutes < 60) {
        timeStr = '${diff.inMinutes}m ago';
      } else if (diff.inHours < 24) {
        timeStr = '${diff.inHours}h ago';
      } else if (diff.inDays < 7) {
        timeStr = '${diff.inDays}d ago';
      } else {
        timeStr =
            '${r.createdAt!.day}/${r.createdAt!.month}/${r.createdAt!.year}';
      }
    }

    switch (r.status) {
      case 'pending':
        return _ActivityData(
          icon: Icons.table_restaurant_rounded,
          iconColor: const Color(0xFFF39C12),
          iconBg: const Color(0xFFFFF8E1),
          title: 'New Booking Request',
          subtitle:
              '$customerName reserved ${r.guests} guests on ${r.date} at ${r.time}',
          tag: 'PENDING',
          tagColor: const Color(0xFFFFF8E1),
          tagTextColor: const Color(0xFFF39C12),
          time: timeStr,
        );
      case 'accepted':
        return _ActivityData(
          icon: Icons.check_rounded,
          iconColor: Colors.blue.shade700,
          iconBg: Colors.blue.shade50,
          title: 'Booking Accepted',
          subtitle:
              '$customerName\'s booking accepted • Awaiting ₹${r.payableAmount.toStringAsFixed(0)} payment',
          tag: 'ACCEPTED',
          tagColor: Colors.blue.shade50,
          tagTextColor: Colors.blue.shade700,
          time: timeStr,
        );
      case 'confirmed':
        return _ActivityData(
          icon: Icons.payment_rounded,
          iconColor: const Color(0xFF27AE60),
          iconBg: const Color(0xFFE8F8EF),
          title: 'Payment Received',
          subtitle:
              '$customerName paid ₹${r.payableAmount.toStringAsFixed(0)} • ${r.guests} guests on ${r.date}',
          tag: 'PAID',
          tagColor: const Color(0xFFE8F8EF),
          tagTextColor: const Color(0xFF27AE60),
          time: timeStr,
        );
      case 'completed':
        return _ActivityData(
          icon: Icons.done_all_rounded,
          iconColor: const Color(0xFF27AE60),
          iconBg: const Color(0xFFE8F8EF),
          title: 'Visit Completed',
          subtitle:
              '$customerName\'s visit completed • ₹${r.payableAmount.toStringAsFixed(0)}',
          tag: 'DONE',
          tagColor: const Color(0xFFE8F8EF),
          tagTextColor: const Color(0xFF27AE60),
          time: timeStr,
        );
      case 'cancelled':
        return _ActivityData(
          icon: Icons.cancel_rounded,
          iconColor: Colors.red.shade400,
          iconBg: const Color(0xFFFFE8E5),
          title: 'Booking Cancelled',
          subtitle:
              '$customerName\'s reservation for ${r.guests} guests on ${r.date} was cancelled',
          tag: 'CANCELLED',
          tagColor: const Color(0xFFFFE8E5),
          tagTextColor: Colors.red.shade400,
          time: timeStr,
        );
      default:
        return _ActivityData(
          icon: Icons.receipt_long_rounded,
          iconColor: Colors.grey,
          iconBg: Colors.grey.shade100,
          title: 'Booking',
          subtitle: '$customerName • ${r.guests} guests',
          tag: r.status.toUpperCase(),
          tagColor: Colors.grey.shade100,
          tagTextColor: Colors.grey,
          time: timeStr,
        );
    }
  }
}

class _ActivityItemWidget extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final String tag;
  final Color tagColor;
  final Color tagTextColor;
  final String time;

  const _ActivityItemWidget({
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
        crossAxisAlignment: CrossAxisAlignment.start,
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
                const SizedBox(height: 6),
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
