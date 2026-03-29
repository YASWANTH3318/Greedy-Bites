import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:greedy_bites/features/auth/presentation/providers/auth_provider.dart';
import 'package:greedy_bites/features/restaurant/presentation/providers/restaurant_provider.dart';
import 'package:greedy_bites/features/customer/data/models/reservation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class OrdersTab extends ConsumerStatefulWidget {
  const OrdersTab({super.key});

  @override
  ConsumerState<OrdersTab> createState() => _OrdersTabState();
}

class _OrdersTabState extends ConsumerState<OrdersTab> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _rawReservations = [];
  List<Reservation> _reservations = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchReservations();
    });
  }

  Future<void> _fetchReservations() async {
    final restId = ref.read(restaurantControllerProvider).restaurant?.id;
    if (restId == null) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      final response = await Supabase.instance.client
          .from('reservations')
          .select('*, profiles:user_id(display_name, phone)')
          .eq('restaurant_id', restId)
          .order('created_at', ascending: false);

      final List<Reservation> list = [];
      final List<Map<String, dynamic>> rawList = [];
      for (var row in (response as List)) {
        final r = Reservation.fromJson(row);
        list.add(r);
        rawList.add(Map<String, dynamic>.from(row));
      }

      setState(() {
        _reservations = list;
        _rawReservations = rawList;
        _isLoading = false;
      });
    } catch (e) {
      print('Error fetching restaurant reservations: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _updateStatus(Reservation reservation, String status, int index) async {
    try {
      await Supabase.instance.client
          .from('reservations')
          .update({'status': status})
          .eq('id', reservation.id!);

      // Send notification to the customer
      await _sendStatusNotification(reservation, status, index);

      _fetchReservations(); // reload

      if (mounted) {
        if (status == 'accepted') {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('✅ Reservation Accepted! Customer has been notified to pay.'),
              backgroundColor: const Color(0xFF27AE60),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 3),
            ),
          );
        } else if (status == 'cancelled') {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Reservation rejected. Customer has been notified.'),
              backgroundColor: Colors.red.shade600,
              behavior: SnackBarBehavior.floating,
            ),
          );
        } else if (status == 'completed') {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('✅ Reservation marked as completed!'),
              backgroundColor: const Color(0xFF27AE60),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      print('Error updating status: $e');
    }
  }

  Future<void> _sendStatusNotification(Reservation reservation, String status, int index) async {
    try {
      final repo = ref.read(authRepositoryProvider);
      final restName = ref.read(restaurantControllerProvider).restaurant?.name ?? 'Restaurant';

      // Get customer profile for display name
      String? customerName;
      if (index < _rawReservations.length) {
        final raw = _rawReservations[index];
        if (raw['profiles'] != null && raw['profiles'] is Map) {
          customerName = (raw['profiles']['display_name'] as String?) ?? 'Customer';
        }
      }

      if (status == 'accepted') {
        // Notify customer: your booking is accepted, please pay
        await repo.createNotification(
          userId: reservation.userId,
          title: '🎉 Reservation Accepted!',
          message:
              'Your table at $restName on ${reservation.date} at ${reservation.time} has been accepted! Please pay ₹${reservation.payableAmount.toStringAsFixed(0)} to confirm your booking.',
          type: 'payment',
        );
      } else if (status == 'cancelled') {
        // Notify customer: booking was rejected
        await repo.createNotification(
          userId: reservation.userId,
          title: '❌ Reservation Declined',
          message:
              'Unfortunately, your table reservation at $restName on ${reservation.date} at ${reservation.time} has been declined. Please try another date/time.',
          type: 'rejection',
        );
      } else if (status == 'completed') {
        // Notify customer: visit completed
        await repo.createNotification(
          userId: reservation.userId,
          title: '⭐ Visit Completed!',
          message:
              'Thank you for dining at $restName! We hope you enjoyed your meal. Please leave a review!',
          type: 'order',
        );
      }
    } catch (e) {
      print('Error sending notification: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final restId = ref.watch(restaurantControllerProvider).restaurant?.id;

    if (restId == null) {
      return Center(
        child: Text(
          'Please register your restaurant first',
          style: GoogleFonts.outfit(fontSize: 16, color: Colors.grey),
        ),
      );
    }

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_reservations.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: Color(0xFFE3F0FF),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.receipt_long_rounded, size: 48, color: Color(0xFF4A90D9)),
            ),
            const SizedBox(height: 24),
            Text('No Bookings Yet',
              style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.bold, color: theme.colorScheme.secondary),
            ),
            const SizedBox(height: 8),
            Text('New table bookings will appear here',
              style: GoogleFonts.outfit(fontSize: 15, color: Colors.grey.shade500),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchReservations,
      child: ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: _reservations.length,
        itemBuilder: (ctx, idx) {
          final res = _reservations[idx];
          final raw = idx < _rawReservations.length ? _rawReservations[idx] : null;

          // Get customer name from joined profile data
          String customerName = 'Customer';
          String? customerPhone;
          if (raw != null && raw['profiles'] != null && raw['profiles'] is Map) {
            customerName = (raw['profiles']['display_name'] as String?) ?? 'Customer';
            customerPhone = raw['profiles']['phone'] as String?;
          }

          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            customerName,
                            style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, color: theme.colorScheme.secondary),
                          ),
                          if (customerPhone != null && customerPhone.isNotEmpty)
                            Text(
                              customerPhone,
                              style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade500),
                            ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: res.isPending ? const Color(0xFFFFF8E1) :
                               res.isAccepted ? Colors.blue.shade50 :
                               res.isConfirmed ? const Color(0xFFE8F8EF) : const Color(0xFFFFE8E5),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        res.statusLabel.toUpperCase(),
                        style: GoogleFonts.outfit(
                          fontSize: 11, fontWeight: FontWeight.bold,
                          color: res.isPending ? const Color(0xFFF39C12) :
                                 res.isAccepted ? Colors.blue.shade700 :
                                 res.isConfirmed ? const Color(0xFF27AE60) : Colors.red,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Booking details
                Row(
                  children: [
                    _InfoChip(icon: Icons.calendar_today_rounded, text: res.date),
                    const SizedBox(width: 12),
                    _InfoChip(icon: Icons.access_time_rounded, text: res.time),
                    const SizedBox(width: 12),
                    _InfoChip(icon: Icons.people_alt_rounded, text: '${res.guests} Guests'),
                  ],
                ),
                const SizedBox(height: 6),
                // Amount info
                Row(
                  children: [
                    _InfoChip(
                      icon: Icons.currency_rupee_rounded,
                      text: '₹${res.payableAmount.toStringAsFixed(0)}',
                    ),
                  ],
                ),
                if (res.specialRequests != null && res.specialRequests!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8F0),
                      border: Border.all(color: theme.primaryColor.withOpacity(0.3)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      res.specialRequests!,
                      style: GoogleFonts.outfit(fontSize: 13, color: theme.colorScheme.secondary),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                if (res.isPending) ...[
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _updateStatus(res, 'cancelled', idx),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red,
                            side: const BorderSide(color: Colors.red),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          child: Text('Reject', style: GoogleFonts.outfit()),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => _updateStatus(res, 'accepted', idx),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.primaryColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          child: Text('Accept Booking', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ] else if (res.isAccepted) ...[
                  // Show waiting for payment badge
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue.shade200),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.blue.shade700,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Waiting for customer payment...',
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.blue.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else if (res.isConfirmed) ...[
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _updateStatus(res, 'completed', idx),
                      icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                      label: Text('Mark as Completed', style: GoogleFonts.outfit()),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF27AE60),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoChip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.grey.shade500),
        const SizedBox(width: 4),
        Text(text, style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade600, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
