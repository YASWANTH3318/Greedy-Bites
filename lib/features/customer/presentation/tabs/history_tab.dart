import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:greedy_bites/features/auth/presentation/providers/auth_provider.dart';
import 'package:greedy_bites/features/customer/presentation/providers/customer_provider.dart';
import 'package:greedy_bites/features/customer/data/models/reservation.dart';
import 'package:greedy_bites/features/payment/razorpay_service.dart';
import 'package:greedy_bites/features/payment/payment_service.dart';
import 'package:greedy_bites/features/payment/payment_success_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CustomerHistoryTab extends ConsumerStatefulWidget {
  const CustomerHistoryTab({super.key});

  @override
  ConsumerState<CustomerHistoryTab> createState() => _CustomerHistoryTabState();
}

class _CustomerHistoryTabState extends ConsumerState<CustomerHistoryTab> {
  late RazorpayService _razorpayService;
  Reservation? _currentPayingReservation;
  bool _isPaymentInProgress = false;

  @override
  void initState() {
    super.initState();
    _razorpayService = RazorpayService();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadReservations();
    });
  }

  @override
  void dispose() {
    _razorpayService.dispose();
    super.dispose();
  }

  void _loadReservations() {
    final userId = ref.read(authControllerProvider).user?.id;
    if (userId != null) {
      ref
          .read(reservationControllerProvider.notifier)
          .loadReservations(userId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reservationState = ref.watch(reservationControllerProvider);

    if (reservationState.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (reservationState.reservations.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF0E0),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(Icons.history_rounded,
                  size: 48, color: theme.primaryColor),
            ),
            const SizedBox(height: 20),
            Text(
              'No Reservations Yet',
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.secondary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Your table bookings will appear here',
              style: GoogleFonts.outfit(
                fontSize: 14,
                color: Colors.grey.shade500,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async => _loadReservations(),
      child: ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: reservationState.reservations.length,
        itemBuilder: (context, index) {
          final reservation = reservationState.reservations[index];
          return _ReservationCard(
            reservation: reservation,
            onCancel: reservation.isPending
                ? () => _cancelReservation(reservation)
                : null,
            onPay: reservation.isAccepted
                ? () => _handlePayment(reservation)
                : null,
            isPaymentInProgress: _isPaymentInProgress &&
                _currentPayingReservation?.id == reservation.id,
          );
        },
      ),
    );
  }

  void _cancelReservation(Reservation reservation) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Cancel Reservation',
            style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        content: Text(
          'Are you sure you want to cancel this reservation?',
          style: GoogleFonts.outfit(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child:
                Text('No', style: GoogleFonts.outfit(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('Cancel Reservation',
                style: GoogleFonts.outfit(
                    color: Colors.red, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final userId = ref.read(authControllerProvider).user?.id;
      if (userId != null) {
        final success = await ref
            .read(reservationControllerProvider.notifier)
            .cancelReservation(reservation.id!, userId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(success
                  ? 'Reservation cancelled'
                  : 'Failed to cancel'),
              backgroundColor:
                  success ? Colors.grey.shade600 : Colors.red,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  void _handlePayment(Reservation reservation) {
    if (_isPaymentInProgress) return;

    setState(() {
      _isPaymentInProgress = true;
      _currentPayingReservation = reservation;
    });

    final user = ref.read(authControllerProvider).user;
    final email = user?.email ?? 'customer@greedybites.com';

    _razorpayService.openCheckout(
      amount: reservation.payableAmount,
      restaurantName: reservation.restaurantName ?? 'Restaurant',
      reservationId: reservation.id!,
      guests: reservation.guests,
      date: reservation.date,
      time: reservation.time,
      customerEmail: email,
      customerPhone: '9999999999', // Razorpay test mode accepts any number
      onSuccess: (result) => _onPaymentSuccess(reservation, result),
      onFailure: (error) => _onPaymentFailure(error),
    );
  }

  Future<void> _onPaymentSuccess(
      Reservation reservation, PaymentResult result) async {
    setState(() => _isPaymentInProgress = false);

    // Update the result with the correct amount
    final completeResult = PaymentResult(
      success: true,
      transactionId: result.transactionId,
      upiRefNumber: result.upiRefNumber,
      bankRefNumber: result.bankRefNumber,
      amount: reservation.payableAmount,
      method: result.method,
      detail: result.detail,
      timestamp: result.timestamp,
    );

    // Show success screen
    if (mounted) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PaymentSuccessScreen(
            result: completeResult,
            restaurantName: reservation.restaurantName ?? 'Restaurant',
          ),
        ),
      );
    }

    // Confirm the reservation
    final userId = ref.read(authControllerProvider).user?.id;
    if (userId != null) {
      final success = await ref
          .read(reservationControllerProvider.notifier)
          .updateReservationStatus(reservation.id!, 'confirmed', userId);

      if (success) {
        await _notifyOwnerPaymentReceived(reservation);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(success
                ? '✅ Payment Successful! Your table is confirmed.'
                : 'Error confirming table'),
            backgroundColor:
                success ? const Color(0xFF27AE60) : Colors.red,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  void _onPaymentFailure(String error) {
    setState(() => _isPaymentInProgress = false);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _notifyOwnerPaymentReceived(Reservation reservation) async {
    try {
      // Look up the restaurant to get the owner_id
      final restaurantData = await Supabase.instance.client
          .from('restaurants')
          .select('owner_id, name')
          .eq('id', reservation.restaurantId)
          .maybeSingle();

      if (restaurantData != null) {
        final ownerId = restaurantData['owner_id'] as String;
        final restName = restaurantData['name'] as String;
        final repo = ref.read(authRepositoryProvider);

        // Notify the restaurant owner
        await repo.createNotification(
          userId: ownerId,
          title: '💰 Payment Received!',
          message:
              'Payment of ₹${reservation.payableAmount.toStringAsFixed(0)} received for table booking on ${reservation.date} at ${reservation.time} (${reservation.guests} guests). Table is now confirmed!',
          type: 'payment',
        );

        // Also send a confirmation notification to the customer
        final userId = ref.read(authControllerProvider).user?.id;
        if (userId != null) {
          await repo.createNotification(
            userId: userId,
            title: '🎉 Table Confirmed!',
            message:
                'Your table at $restName on ${reservation.date} at ${reservation.time} is confirmed! Amount paid: ₹${reservation.payableAmount.toStringAsFixed(0)}. Enjoy your meal!',
            type: 'payment',
          );
        }
      }
    } catch (e) {
      debugPrint('Error sending payment notifications: $e');
    }
  }
}

class _ReservationCard extends StatelessWidget {
  final Reservation reservation;
  final VoidCallback? onCancel;
  final VoidCallback? onPay;
  final bool isPaymentInProgress;

  const _ReservationCard({
    required this.reservation,
    this.onCancel,
    this.onPay,
    this.isPaymentInProgress = false,
  });

  Color _getStatusColor() {
    switch (reservation.status) {
      case 'confirmed':
        return const Color(0xFF27AE60);
      case 'cancelled':
        return Colors.red.shade400;
      case 'completed':
        return const Color(0xFF4A90D9);
      case 'accepted':
        return Colors.blue.shade700;
      default:
        return const Color(0xFFF39C12);
    }
  }

  Color _getStatusBg() {
    switch (reservation.status) {
      case 'confirmed':
        return const Color(0xFFE8F8EF);
      case 'cancelled':
        return const Color(0xFFFFE8E5);
      case 'completed':
        return const Color(0xFFE3F0FF);
      case 'accepted':
        return Colors.blue.shade50;
      default:
        return const Color(0xFFFFF8E1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  reservation.restaurantName ?? 'Restaurant',
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.secondary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _getStatusBg(),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  reservation.statusLabel,
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: _getStatusColor(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _InfoChip(
                  icon: Icons.calendar_today_rounded,
                  text: reservation.date),
              const SizedBox(width: 12),
              _InfoChip(
                  icon: Icons.access_time_rounded,
                  text: reservation.time),
              const SizedBox(width: 12),
              _InfoChip(
                  icon: Icons.people_rounded,
                  text: '${reservation.guests} guests'),
            ],
          ),
          if (reservation.specialRequests != null &&
              reservation.specialRequests!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Note: ${reservation.specialRequests!.split('\n').first}',
              style: GoogleFonts.outfit(
                fontSize: 12,
                color: Colors.grey.shade500,
                fontStyle: FontStyle.italic,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],

          // Show payable amount for accepted reservations
          if (reservation.isAccepted) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F7FF),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF2B70C9).withOpacity(0.2)),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline_rounded,
                      size: 18, color: Colors.blue.shade700),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Payment of ₹${reservation.payableAmount.toStringAsFixed(0)} required to confirm your table',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        color: Colors.blue.shade800,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          if (onCancel != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: onCancel,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red.shade400,
                  side: BorderSide(color: Colors.red.shade300),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
                child: Text('Cancel Reservation',
                    style: GoogleFonts.outfit(
                        fontSize: 13, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
          if (onPay != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: isPaymentInProgress ? null : onPay,
                icon: isPaymentInProgress
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.payment_rounded, size: 18),
                label: Text(
                    isPaymentInProgress
                        ? 'Processing...'
                        : 'Pay ₹${reservation.payableAmount.toStringAsFixed(0)} Now',
                    style: GoogleFonts.outfit(
                        fontSize: 14, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2B70C9),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ],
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
        Icon(icon, size: 14, color: Colors.grey.shade400),
        const SizedBox(width: 4),
        Text(
          text,
          style: GoogleFonts.outfit(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }
}
