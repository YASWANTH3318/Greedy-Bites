import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:greedy_bites/features/restaurant/presentation/providers/restaurant_provider.dart';
import 'package:greedy_bites/features/customer/data/models/reservation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AnalyticsTab extends ConsumerStatefulWidget {
  const AnalyticsTab({super.key});

  @override
  ConsumerState<AnalyticsTab> createState() => _AnalyticsTabState();
}

class _AnalyticsTabState extends ConsumerState<AnalyticsTab>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  String _selectedPeriod = 'All Time';

  // Live stats
  List<Reservation> _allReservations = [];
  double _totalRevenue = 0;
  int _totalOrders = 0;
  double _avgOrderValue = 0;
  int _confirmedCount = 0;
  int _completedCount = 0;
  int _cancelledCount = 0;
  int _pendingCount = 0;
  int _acceptedCount = 0;
  int _uniqueCustomers = 0;
  Map<String, int> _guestDistribution = {};
  Map<String, double> _dailyRevenue = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {}); // trigger rebuild for IndexedStack
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadAnalytics());
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAnalytics() async {
    final restId = ref.read(restaurantControllerProvider).restaurant?.id;
    if (restId == null) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      final response = await Supabase.instance.client
          .from('reservations')
          .select('id, status, guests, user_id, created_at, special_requests, restaurant_id, date, time')
          .eq('restaurant_id', restId)
          .order('created_at', ascending: false);

      final List<Reservation> reservations = [];
      for (var row in (response as List)) {
        reservations.add(Reservation.fromJson(row));
      }

      _processData(reservations);

      setState(() {
        _allReservations = reservations;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading analytics: $e');
      setState(() => _isLoading = false);
    }
  }

  void _processData(List<Reservation> reservations) {
    // Filter by period
    List<Reservation> filtered = reservations;
    final now = DateTime.now();
    if (_selectedPeriod == 'Today') {
      filtered = reservations.where((r) {
        if (r.createdAt == null) return false;
        return r.createdAt!.year == now.year &&
            r.createdAt!.month == now.month &&
            r.createdAt!.day == now.day;
      }).toList();
    } else if (_selectedPeriod == 'This Week') {
      final weekStart = now.subtract(Duration(days: now.weekday - 1));
      filtered = reservations.where((r) {
        if (r.createdAt == null) return false;
        return r.createdAt!.isAfter(weekStart);
      }).toList();
    } else if (_selectedPeriod == 'This Month') {
      filtered = reservations.where((r) {
        if (r.createdAt == null) return false;
        return r.createdAt!.year == now.year && r.createdAt!.month == now.month;
      }).toList();
    }

    final paidOrders = filtered
        .where((r) => r.status == 'confirmed' || r.status == 'completed')
        .toList();

    double revenue = 0;
    for (final r in paidOrders) {
      revenue += r.payableAmount;
    }

    // Status breakdown
    final confirmed = filtered.where((r) => r.status == 'confirmed').length;
    final completed = filtered.where((r) => r.status == 'completed').length;
    final cancelled = filtered.where((r) => r.status == 'cancelled').length;
    final pending = filtered.where((r) => r.status == 'pending').length;
    final accepted = filtered.where((r) => r.status == 'accepted').length;

    // Unique customers
    final uniqueUsers = filtered.map((r) => r.userId).toSet();

    // Guest distribution
    Map<String, int> guestDist = {};
    for (final r in filtered) {
      final key = r.guests <= 2
          ? '1-2 Guests'
          : r.guests <= 4
              ? '3-4 Guests'
              : r.guests <= 6
                  ? '5-6 Guests'
                  : '7+ Guests';
      guestDist[key] = (guestDist[key] ?? 0) + 1;
    }

    // Daily revenue (last 7 days)
    Map<String, double> dailyRev = {};
    final dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    for (int i = 6; i >= 0; i--) {
      final day = now.subtract(Duration(days: i));
      final dayName = dayNames[day.weekday - 1];
      dailyRev[dayName] = 0;
    }
    for (final r in paidOrders) {
      if (r.createdAt != null) {
        final diff = now.difference(r.createdAt!).inDays;
        if (diff < 7) {
          final dayName = dayNames[r.createdAt!.weekday - 1];
          dailyRev[dayName] = (dailyRev[dayName] ?? 0) + r.payableAmount;
        }
      }
    }

    _totalRevenue = revenue;
    _totalOrders = filtered.length;
    _avgOrderValue = paidOrders.isNotEmpty ? revenue / paidOrders.length : 0;
    _confirmedCount = confirmed;
    _completedCount = completed;
    _cancelledCount = cancelled;
    _pendingCount = pending;
    _acceptedCount = accepted;
    _uniqueCustomers = uniqueUsers.length;
    _guestDistribution = guestDist;
    _dailyRevenue = dailyRev;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: _loadAnalytics,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Text(
                'Analytics',
                style: GoogleFonts.outfit(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.secondary,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Tab Bar
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: TabBar(
                controller: _tabController,
                isScrollable: true,
                labelColor: theme.primaryColor,
                unselectedLabelColor: Colors.grey.shade500,
                indicatorColor: theme.primaryColor,
                indicatorWeight: 3,
                labelStyle: GoogleFonts.outfit(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                unselectedLabelStyle: GoogleFonts.outfit(fontSize: 13),
                tabAlignment: TabAlignment.start,
                tabs: const [
                  Tab(text: 'Revenue'),
                  Tab(text: 'Orders'),
                  Tab(text: 'Customers'),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Period Selector
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedPeriod,
                        isDense: true,
                        style: GoogleFonts.outfit(
                          fontSize: 14,
                          color: theme.colorScheme.secondary,
                        ),
                        items: [
                          'Today',
                          'This Week',
                          'This Month',
                          'All Time'
                        ]
                            .map((e) => DropdownMenuItem(
                                  value: e,
                                  child: Text(e),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(() {
                              _selectedPeriod = v;
                              _processData(_allReservations);
                            });
                          }
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Tab Content (non-swiping, just showing all in scroll)
            IndexedStack(
              index: _tabController.index,
              children: [
                _buildRevenueContent(theme),
                _buildOrdersContent(theme),
                _buildCustomersContent(theme),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════ REVENUE TAB ═══════════
  Widget _buildRevenueContent(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          // Total Revenue Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F8EF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.attach_money_rounded,
                          color: Color(0xFF27AE60), size: 22),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total Revenue',
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            color: Colors.grey.shade500,
                          ),
                        ),
                        Text(
                          '₹${_totalRevenue.toStringAsFixed(0)}',
                          style: GoogleFonts.outfit(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.secondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Avg Order Value + Paid Orders
          Row(
            children: [
              Expanded(
                child: _MiniStat(
                  icon: Icons.shopping_bag_rounded,
                  label: 'Avg Order Value',
                  value: '₹${_avgOrderValue.toStringAsFixed(0)}',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MiniStat(
                  icon: Icons.receipt_rounded,
                  label: 'Paid Orders',
                  value: '${_confirmedCount + _completedCount}',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Revenue Chart
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Revenue (Last 7 Days)',
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.secondary,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 180,
                  child: CustomPaint(
                    size: const Size(double.infinity, 180),
                    painter: _BarChartPainter(
                      data: _dailyRevenue,
                      color: theme.primaryColor,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: _dailyRevenue.keys
                      .map((d) => Text(
                            d,
                            style: GoogleFonts.outfit(
                              fontSize: 11,
                              color: Colors.grey.shade500,
                            ),
                          ))
                      .toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // ═══════════ ORDERS TAB ═══════════
  Widget _buildOrdersContent(ThemeData theme) {
    final totalFiltered = _totalOrders;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          // Total Orders
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total Orders',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    color: Colors.grey.shade500,
                  ),
                ),
                Text(
                  '$totalFiltered',
                  style: GoogleFonts.outfit(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.secondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Status breakdown
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Order Status Breakdown',
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.secondary,
                  ),
                ),
                const SizedBox(height: 20),

                // Donut chart
                if (totalFiltered > 0)
                  Center(
                    child: SizedBox(
                      height: 130,
                      width: 130,
                      child: CustomPaint(
                        painter: _StatusDonutPainter(
                          pending: _pendingCount,
                          accepted: _acceptedCount,
                          confirmed: _confirmedCount,
                          completed: _completedCount,
                          cancelled: _cancelledCount,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 20),

                _StatusRow(
                  color: const Color(0xFFF39C12),
                  label: 'Pending',
                  count: _pendingCount,
                  total: totalFiltered,
                ),
                _StatusRow(
                  color: const Color(0xFF2B70C9),
                  label: 'Accepted (Awaiting Payment)',
                  count: _acceptedCount,
                  total: totalFiltered,
                ),
                _StatusRow(
                  color: const Color(0xFF27AE60),
                  label: 'Confirmed (Paid)',
                  count: _confirmedCount,
                  total: totalFiltered,
                ),
                _StatusRow(
                  color: const Color(0xFF1ABC9C),
                  label: 'Completed',
                  count: _completedCount,
                  total: totalFiltered,
                ),
                _StatusRow(
                  color: Colors.red.shade400,
                  label: 'Cancelled',
                  count: _cancelledCount,
                  total: totalFiltered,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // ═══════════ CUSTOMERS TAB ═══════════
  Widget _buildCustomersContent(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          // Unique customers
          Row(
            children: [
              Expanded(
                child: _MiniStat(
                  icon: Icons.people_rounded,
                  label: 'Unique Customers',
                  value: '$_uniqueCustomers',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MiniStat(
                  icon: Icons.repeat_rounded,
                  label: 'Total Bookings',
                  value: '$_totalOrders',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Guest Distribution
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Guest Group Sizes',
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.secondary,
                  ),
                ),
                const SizedBox(height: 16),
                if (_guestDistribution.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Center(
                      child: Text(
                        'No data yet',
                        style: GoogleFonts.outfit(
                          fontSize: 14,
                          color: Colors.grey.shade400,
                        ),
                      ),
                    ),
                  )
                else
                  ..._guestDistribution.entries.map((entry) {
                    final pct = _totalOrders > 0
                        ? (entry.value / _totalOrders * 100)
                        : 0.0;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                entry.key,
                                style: GoogleFonts.outfit(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: theme.colorScheme.secondary,
                                ),
                              ),
                              Text(
                                '${entry.value} (${pct.toStringAsFixed(0)}%)',
                                style: GoogleFonts.outfit(
                                  fontSize: 13,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: pct / 100,
                              backgroundColor: Colors.grey.shade100,
                              color: theme.primaryColor,
                              minHeight: 8,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

// ═══════════ HELPER WIDGETS ═══════════

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _MiniStat({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: Colors.grey.shade500),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    color: Colors.grey.shade500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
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

class _StatusRow extends StatelessWidget {
  final Color color;
  final String label;
  final int count;
  final int total;

  const _StatusRow({
    required this.color,
    required this.label,
    required this.count,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    final pct = total > 0 ? (count / total * 100) : 0.0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 13,
                color: Colors.grey.shade600,
              ),
            ),
          ),
          Text(
            '$count (${pct.toStringAsFixed(0)}%)',
            style: GoogleFonts.outfit(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.secondary,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════ CHART PAINTERS ═══════════

class _BarChartPainter extends CustomPainter {
  final Map<String, double> data;
  final Color color;

  _BarChartPainter({required this.data, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final maxVal = data.values.fold(0.0, (a, b) => a > b ? a : b);
    if (maxVal == 0) {
      // Draw flat line
      final paint = Paint()
        ..color = color.withValues(alpha: 0.2)
        ..strokeWidth = 2;
      canvas.drawLine(
        Offset(0, size.height - 10),
        Offset(size.width, size.height - 10),
        paint,
      );
      return;
    }

    final barWidth = (size.width / data.length) * 0.6;
    final spacing = size.width / data.length;

    int i = 0;
    for (final entry in data.entries) {
      final barHeight = (entry.value / maxVal) * (size.height - 20);
      final x = i * spacing + (spacing - barWidth) / 2;
      final y = size.height - barHeight;

      final paint = Paint()
        ..color = entry.value > 0 ? color : color.withValues(alpha: 0.15)
        ..style = PaintingStyle.fill;

      final rrect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, barWidth, barHeight),
        const Radius.circular(4),
      );
      canvas.drawRRect(rrect, paint);

      // Value label on top of bar
      if (entry.value > 0) {
        final textPainter = TextPainter(
          text: TextSpan(
            text: '₹${entry.value.toStringAsFixed(0)}',
            style: TextStyle(
              fontSize: 9,
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
          textDirection: TextDirection.ltr,
        );
        textPainter.layout();
        textPainter.paint(
          canvas,
          Offset(x + (barWidth - textPainter.width) / 2, y - 14),
        );
      }

      i++;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _StatusDonutPainter extends CustomPainter {
  final int pending;
  final int accepted;
  final int confirmed;
  final int completed;
  final int cancelled;

  _StatusDonutPainter({
    required this.pending,
    required this.accepted,
    required this.confirmed,
    required this.completed,
    required this.cancelled,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final total = pending + accepted + confirmed + completed + cancelled;
    if (total == 0) return;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    const strokeWidth = 24.0;

    final segments = [
      {'value': pending, 'color': const Color(0xFFF39C12)},
      {'value': accepted, 'color': const Color(0xFF2B70C9)},
      {'value': confirmed, 'color': const Color(0xFF27AE60)},
      {'value': completed, 'color': const Color(0xFF1ABC9C)},
      {'value': cancelled, 'color': Colors.red.shade400},
    ];

    double startAngle = -1.57; // Start from top
    for (final seg in segments) {
      final value = seg['value'] as int;
      if (value == 0) continue;

      final sweep = (value / total) * 6.2832; // 2*pi
      final paint = Paint()
        ..color = seg['color'] as Color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius - strokeWidth / 2),
        startAngle,
        sweep,
        false,
        paint,
      );
      startAngle += sweep;
    }

    // Center text
    final textPainter = TextPainter(
      text: TextSpan(
        text: '$total',
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: Color(0xFF2C3E50),
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(
        center.dx - textPainter.width / 2,
        center.dy - textPainter.height / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
