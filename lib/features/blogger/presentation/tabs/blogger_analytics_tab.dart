import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:math' as math;

class BloggerAnalyticsTab extends StatefulWidget {
  const BloggerAnalyticsTab({super.key});

  @override
  State<BloggerAnalyticsTab> createState() => _BloggerAnalyticsTabState();
}

class _BloggerAnalyticsTabState extends State<BloggerAnalyticsTab>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedPeriod = '7 Days';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Period Selector
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: ['7 Days', '30 Days', '90 Days', 'All Time']
                  .map((period) => Expanded(
                        child: GestureDetector(
                          onTap: () => setState(
                              () => _selectedPeriod = period),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: _selectedPeriod == period
                                  ? theme.primaryColor
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              period,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.outfit(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: _selectedPeriod == period
                                    ? Colors.white
                                    : Colors.grey.shade500,
                              ),
                            ),
                          ),
                        ),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: 20),

          // Overview Stats
          Row(
            children: const [
              _OverviewStat(
                label: 'Total Views',
                value: '0',
                icon: Icons.visibility_rounded,
                color: Color(0xFF4A90D9),
                trend: '+0%',
              ),
              SizedBox(width: 12),
              _OverviewStat(
                label: 'Engagement',
                value: '0%',
                icon: Icons.favorite_rounded,
                color: Color(0xFFE74C3C),
                trend: '+0%',
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: const [
              _OverviewStat(
                label: 'New Followers',
                value: '0',
                icon: Icons.person_add_rounded,
                color: Color(0xFF27AE60),
                trend: '+0%',
              ),
              SizedBox(width: 12),
              _OverviewStat(
                label: 'Earnings',
                value: '₹0',
                icon: Icons.currency_rupee_rounded,
                color: Color(0xFFF39C12),
                trend: '+0%',
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Views Chart
          Text(
            'Views Over Time',
            style: GoogleFonts.outfit(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.secondary,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            height: 180,
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: CustomPaint(
              painter: _ViewsChartPainter(theme.primaryColor),
            ),
          ),
          const SizedBox(height: 24),

          // Content Performance
          Text(
            'Content Performance',
            style: GoogleFonts.outfit(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.secondary,
            ),
          ),
          const SizedBox(height: 12),
          _PerformanceItem(
            label: 'Blog Posts',
            count: '0',
            views: '0 views',
            color: theme.primaryColor,
          ),
          const SizedBox(height: 8),
          _PerformanceItem(
            label: 'Video Reels',
            count: '0',
            views: '0 views',
            color: const Color(0xFFE74C3C),
          ),
          const SizedBox(height: 8),
          _PerformanceItem(
            label: 'Food Reviews',
            count: '0',
            views: '0 views',
            color: const Color(0xFF27AE60),
          ),
          const SizedBox(height: 24),

          // Top Posts
          Text(
            'Top Performing Posts',
            style: GoogleFonts.outfit(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.secondary,
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(Icons.trending_up_rounded,
                      size: 40, color: Colors.grey.shade300),
                  const SizedBox(height: 8),
                  Text(
                    'No data yet',
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      color: Colors.grey.shade500,
                    ),
                  ),
                  Text(
                    'Create posts to see performance data',
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      color: Colors.grey.shade400,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OverviewStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final String trend;

  const _OverviewStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.trend,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 6,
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
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 18),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F8EF),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    trend,
                    style: GoogleFonts.outfit(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF27AE60),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: GoogleFonts.outfit(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.secondary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 12,
                color: Colors.grey.shade500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PerformanceItem extends StatelessWidget {
  final String label;
  final String count;
  final String views;
  final Color color;

  const _PerformanceItem({
    required this.label,
    required this.count,
    required this.views,
    required this.color,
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
            color: Colors.black.withOpacity(0.02),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 36,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.secondary,
              ),
            ),
          ),
          Text(
            '$count posts',
            style: GoogleFonts.outfit(
              fontSize: 13,
              color: Colors.grey.shade500,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            views,
            style: GoogleFonts.outfit(
              fontSize: 12,
              color: Colors.grey.shade400,
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewsChartPainter extends CustomPainter {
  final Color color;

  _ViewsChartPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withOpacity(0.2)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final fillPaint = Paint()
      ..color = color.withOpacity(0.05)
      ..style = PaintingStyle.fill;

    // Baseline
    final basePaint = Paint()
      ..color = Colors.grey.shade200
      ..strokeWidth = 1;

    for (var i = 0; i < 4; i++) {
      final y = size.height * (i / 3.0);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), basePaint);
    }

    // Flat line (no data)
    final path = Path();
    path.moveTo(0, size.height * 0.8);
    for (var i = 0; i <= 6; i++) {
      final x = size.width * (i / 6.0);
      final y = size.height * (0.78 + 0.04 * math.sin(i.toDouble()));
      path.lineTo(x, y);
    }
    canvas.drawPath(path, paint);

    // Fill
    final fillPath = Path.from(path);
    fillPath.lineTo(size.width, size.height);
    fillPath.lineTo(0, size.height);
    fillPath.close();
    canvas.drawPath(fillPath, fillPaint);

    // Day labels
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    for (var i = 0; i < days.length; i++) {
      final tp = TextPainter(
        text: TextSpan(
          text: days[i],
          style: TextStyle(fontSize: 10, color: Colors.grey.shade400),
        ),
        textDirection: TextDirection.ltr,
      );
      tp.layout();
      tp.paint(canvas, Offset(size.width * (i / 6.0) - tp.width / 2, size.height + 4));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
