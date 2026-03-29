import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:greedy_bites/core/services/location_service.dart';
import 'package:greedy_bites/features/auth/presentation/providers/auth_provider.dart';
import 'package:greedy_bites/features/customer/data/models/reservation.dart';
import 'package:greedy_bites/features/customer/presentation/providers/customer_provider.dart';
import 'package:greedy_bites/features/restaurant/data/models/restaurant.dart';
import 'package:greedy_bites/features/restaurant/data/models/menu_item.dart' as mi;
import 'package:intl/intl.dart';

class RestaurantDetailScreen extends ConsumerStatefulWidget {
  final Restaurant restaurant;

  const RestaurantDetailScreen({super.key, required this.restaurant});

  @override
  ConsumerState<RestaurantDetailScreen> createState() =>
      _RestaurantDetailScreenState();
}

class _RestaurantDetailScreenState
    extends ConsumerState<RestaurantDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Reservation state
  DateTime? _selectedDate;
  String? _selectedTime;
  int _guests = 2;
  final _specialRequestsController = TextEditingController();

  // Menu
  List<mi.MenuItem> _menuItems = [];
  bool _isMenuLoading = true;

  final Map<mi.MenuItem, int> _preOrderItems = {};

  // Table booking mapped to ₹15/guest now. Customer doesn't see split.
  double get _tableBookingCost => _guests * 15.0;
  
  double get _preOrderTotalCost {
    double total = 0;
    _preOrderItems.forEach((item, qty) {
      total += item.price * qty;
    });
    return total;
  }
  
  double get _preOrderAdvanceCost => _preOrderTotalCost * 0.10;
  
  double get _totalAdvanceAmount => _tableBookingCost + _preOrderAdvanceCost;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadMenu();
  }

  Future<void> _loadMenu() async {
    final repo = ref.read(customerRepositoryProvider);
    final items =
        await repo.getRestaurantMenu(widget.restaurant.id!);
    if (mounted) {
      setState(() {
        _menuItems = items;
        // Pre-fill quantities to 0
        for (var item in items) {
          _preOrderItems[item] = 0;
        }
        _isMenuLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _specialRequestsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final restaurant = widget.restaurant;
    final distance = ref
        .read(customerControllerProvider.notifier)
        .getDistanceToRestaurant(restaurant);

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F0),
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxScrolled) {
          return [
            // ─── Hero Header ───
            SliverAppBar(
              expandedHeight: 220,
              pinned: true,
              backgroundColor: const Color(0xFFFFF8F0),
              leading: Padding(
                padding: const EdgeInsets.all(8),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: IconButton(
                    icon: Icon(Icons.arrow_back_rounded,
                        color: theme.colorScheme.secondary, size: 22),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ),
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        theme.primaryColor.withOpacity(0.3),
                        const Color(0xFFFFF0E0),
                        const Color(0xFFFFE8D0),
                      ],
                    ),
                  ),
                  child: Stack(
                    children: [
                      if (restaurant.imageUrl != null &&
                          restaurant.imageUrl!.isNotEmpty)
                        Positioned.fill(
                          child: Image.network(
                            restaurant.imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                const SizedBox(),
                          ),
                        ),
                      // Gradient overlay
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withOpacity(0.5),
                              ],
                            ),
                          ),
                        ),
                      ),
                      // Restaurant name at bottom
                      Positioned(
                        bottom: 16,
                        left: 20,
                        right: 20,
                        child: Text(
                          restaurant.name,
                          style: GoogleFonts.outfit(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            shadows: [
                              Shadow(
                                color: Colors.black.withOpacity(0.3),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ];
        },
        body: Column(
          children: [
            // ─── Info Row ───
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                children: [
                  // Rating
                  Icon(Icons.star_rounded,
                      size: 20, color: const Color(0xFFF39C12)),
                  const SizedBox(width: 4),
                  Text(
                    restaurant.rating > 0
                        ? restaurant.rating.toStringAsFixed(1)
                        : 'New',
                    style: GoogleFonts.outfit(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.secondary,
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Delivery time
                  Icon(Icons.access_time_rounded,
                      size: 18, color: Colors.grey.shade500),
                  const SizedBox(width: 4),
                  Text(
                    restaurant.deliveryTime,
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  if (distance != null) ...[
                    const SizedBox(width: 16),
                    Icon(Icons.location_on_rounded,
                        size: 18, color: Colors.grey.shade500),
                    const SizedBox(width: 4),
                    Text(
                      LocationService.formatDistance(distance),
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ─── Tags ───
            if (restaurant.tags.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: restaurant.tags
                      .take(4)
                      .map((tag) => Container(
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border:
                                  Border.all(color: Colors.grey.shade300),
                            ),
                            child: Text(
                              tag,
                              style: GoogleFonts.outfit(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: theme.colorScheme.secondary,
                              ),
                            ),
                          ))
                      .toList(),
                ),
              ),
            const SizedBox(height: 16),

            // ─── Tab Bar ───
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.03),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: TabBar(
                controller: _tabController,
                labelColor: theme.primaryColor,
                unselectedLabelColor: Colors.grey.shade500,
                indicatorColor: theme.primaryColor,
                indicatorWeight: 3,
                indicatorSize: TabBarIndicatorSize.label,
                dividerColor: Colors.transparent,
                labelStyle: GoogleFonts.outfit(
                    fontSize: 14, fontWeight: FontWeight.w600),
                isScrollable: true,
                tabs: const [
                  Tab(text: 'Reserve'),
                  Tab(text: 'Menu'),
                  Tab(text: 'Ambiance'),
                  Tab(text: 'Reviews'),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // ─── Tab Content ───
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildReserveTab(theme),
                  _buildMenuTab(theme),
                  _buildAmbianceTab(theme),
                  _buildReviewsTab(theme),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════ RESERVE TAB ═══════════
  Widget _buildReserveTab(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Date & Time Selection
          Row(
            children: [
              // Date Picker
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Select Date',
                      style: GoogleFonts.outfit(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.secondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: () async {
                        final DateTime? picked = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now(),
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(const Duration(days: 60)),
                        );
                        if (picked != null && mounted) {
                          setState(() {
                            _selectedDate = picked;
                          });
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.calendar_today_rounded, color: theme.primaryColor),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _selectedDate != null 
                                    ? DateFormat('MMM dd, yyyy').format(_selectedDate!) 
                                    : 'Choose date',
                                style: GoogleFonts.outfit(
                                  fontSize: 14,
                                  color: _selectedDate != null ? theme.colorScheme.secondary : Colors.grey.shade500,
                                  fontWeight: _selectedDate != null ? FontWeight.bold : FontWeight.normal,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              // Time Picker
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Select Time',
                      style: GoogleFonts.outfit(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.secondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: () async {
                        final TimeOfDay? picked = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay.now(),
                        );
                        if (picked != null && mounted) {
                          setState(() {
                            _selectedTime = picked.format(context);
                          });
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.access_time_rounded, color: theme.primaryColor),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _selectedTime ?? 'Choose time',
                                style: GoogleFonts.outfit(
                                  fontSize: 14,
                                  color: _selectedTime != null ? theme.colorScheme.secondary : Colors.grey.shade500,
                                  fontWeight: _selectedTime != null ? FontWeight.bold : FontWeight.normal,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Number of Guests
          Text(
            'Number of Guests',
            style: GoogleFonts.outfit(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.secondary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _GuestButton(
                icon: Icons.remove_rounded,
                onTap: () {
                  if (_guests > 1) setState(() => _guests--);
                },
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  '$_guests',
                  style: GoogleFonts.outfit(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.secondary,
                  ),
                ),
              ),
              _GuestButton(
                icon: Icons.add_rounded,
                onTap: () {
                  if (_guests < 20) setState(() => _guests++);
                },
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Special Requests
          Text(
            'Special Requests (Optional)',
            style: GoogleFonts.outfit(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.secondary,
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _specialRequestsController,
            maxLines: 3,
            style: GoogleFonts.outfit(fontSize: 14),
            decoration: InputDecoration(
              hintText: 'e.g. Birthday Party, Window Seat...',
              hintStyle:
                  GoogleFonts.outfit(color: Colors.grey.shade400),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide:
                    BorderSide(color: theme.primaryColor.withOpacity(0.3)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide:
                    BorderSide(color: theme.primaryColor, width: 2),
              ),
              contentPadding: const EdgeInsets.all(14),
            ),
          ),
          const SizedBox(height: 20),

          // Pre-order Card
          InkWell(
            onTap: _isMenuLoading ? null : _showPreOrderModal,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF0E0),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.restaurant_menu_rounded,
                        color: theme.primaryColor, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pre-order Food',
                          style: GoogleFonts.outfit(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.secondary,
                          ),
                        ),
                        Text(
                          _preOrderTotalCost > 0
                              ? '${_preOrderItems.values.where((q) => q > 0).length} items selected (₹${_preOrderTotalCost.toStringAsFixed(0)})'
                              : 'Order your food in advance to save time',
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            color: _preOrderTotalCost > 0 ? theme.primaryColor : Colors.grey.shade500,
                            fontWeight: _preOrderTotalCost > 0 ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded,
                      color: Colors.grey.shade400),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Book Table Button
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton.icon(
              onPressed: (_selectedDate != null && _selectedTime != null) ? _showConfirmation : null,
              icon: const Icon(Icons.check_circle_rounded, size: 20),
              label: Text(
                'Book Table',
                style: GoogleFonts.outfit(
                    fontSize: 16, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.primaryColor,
                foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.grey.shade300,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                elevation: 0,
              ),
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  void _showPreOrderModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.8,
              decoration: const BoxDecoration(
                color: Color(0xFFFFF8F0),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 12, bottom: 20),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Text(
                    'Pre-order Food',
                    style: GoogleFonts.outfit(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Pay 10% advance now, rest at the restaurant',
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: _menuItems.length,
                      itemBuilder: (ctx, idx) {
                        final item = _menuItems[idx];
                        final qty = _preOrderItems[item] ?? 0;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.name,
                                      style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                                    ),
                                    Text(
                                      '₹${item.price.toStringAsFixed(0)}',
                                      style: GoogleFonts.outfit(
                                          color: Theme.of(context).primaryColor,
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                              ),
                              Row(
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.remove_circle_outline),
                                    onPressed: qty > 0 ? () {
                                      setModalState(() {
                                        _preOrderItems[item] = qty - 1;
                                      });
                                      setState(() {}); // specific UI update behind modal
                                    } : null,
                                  ),
                                  Text('$qty', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16)),
                                  IconButton(
                                    icon: const Icon(Icons.add_circle_outline),
                                    onPressed: () {
                                      setModalState(() {
                                        _preOrderItems[item] = qty + 1;
                                      });
                                      setState(() {});
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          offset: const Offset(0, -4),
                          blurRadius: 10,
                        )
                      ],
                    ),
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).primaryColor,
                        minimumSize: const Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text('Done selecting', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showConfirmation() {
    final theme = Theme.of(context);
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate!);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Confirm Reservation',
          style: GoogleFonts.outfit(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.secondary,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ConfirmRow('Restaurant', widget.restaurant.name),
            _ConfirmRow('Date', dateStr),
            _ConfirmRow('Time', _selectedTime!),
            _ConfirmRow('Number of Guests', '$_guests'),
            const Divider(height: 24),
            _ConfirmRow('Table Fee (₹15/guest)', '₹${_tableBookingCost.toStringAsFixed(0)}'),
            if (_preOrderTotalCost > 0)
              _ConfirmRow('Food Advance (10%)', '₹${_preOrderAdvanceCost.toStringAsFixed(0)}'),
            const SizedBox(height: 8),
            _ConfirmRow('Total Advance Payable', '₹${_totalAdvanceAmount.toStringAsFixed(0)}', isBold: true),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Cancel',
                style: GoogleFonts.outfit(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _bookTable(dateStr);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.primaryColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            child: Text('Create Request',
                style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Future<void> _bookTable(String date) async {
    final userId = ref.read(authControllerProvider).user?.id;
    if (userId == null) return;

    // Build special requests string that embeds the food order for the restaurant owner to read
    String specialNote = _specialRequestsController.text.trim();
    if (_preOrderTotalCost > 0) {
      specialNote += '\n\n--- PRE-ORDERED FOOD ---\n';
      _preOrderItems.forEach((item, qty) {
        if (qty > 0) specialNote += '- ${qty}x ${item.name}\n';
      });
      specialNote += 'Advance paid: ₹${_preOrderAdvanceCost.toStringAsFixed(0)} (10%)';
    }

    final reservation = Reservation(
      userId: userId,
      restaurantId: widget.restaurant.id!,
      date: date,
      time: _selectedTime!,
      guests: _guests,
      specialRequests: specialNote.isNotEmpty ? specialNote : null,
    );

    final success = await ref
        .read(reservationControllerProvider.notifier)
        .createReservation(reservation);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success
              ? 'Reservation request sent! Please wait for confirmation.'
              : 'Failed to create reservation'),
          backgroundColor:
              success ? const Color(0xFF27AE60) : Colors.red,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
      if (success) {
        setState(() {
          _selectedDate = null;
          _selectedTime = null;
          _guests = 2;
          _specialRequestsController.clear();
        });
      }
    }
  }

  // ═══════════ MENU TAB ═══════════
  Widget _buildMenuTab(ThemeData theme) {
    if (_isMenuLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_menuItems.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.restaurant_menu_rounded,
                size: 56, color: Colors.grey.shade300),
            const SizedBox(height: 12),
            Text(
              'Menu not available yet',
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade500,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'The restaurant hasn\'t added menu items yet',
              style: GoogleFonts.outfit(
                fontSize: 13,
                color: Colors.grey.shade400,
              ),
            ),
          ],
        ),
      );
    }

    // Group menu items by category
    final grouped = <String, List<mi.MenuItem>>{};
    for (final item in _menuItems) {
      grouped.putIfAbsent(item.category, () => []).add(item);
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: grouped.entries.map((entry) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              entry.key,
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.secondary,
              ),
            ),
            const SizedBox(height: 10),
            ...entry.value.map((item) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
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
                      // Veg/Non-veg indicator
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          border: Border.all(
                              color: item.isVeg
                                  ? const Color(0xFF27AE60)
                                  : const Color(0xFFE74C3C),
                              width: 2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Center(
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: item.isVeg
                                  ? const Color(0xFF27AE60)
                                  : const Color(0xFFE74C3C),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: GoogleFonts.outfit(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: theme.colorScheme.secondary,
                              ),
                            ),
                            if (item.description.isNotEmpty)
                              Text(
                                item.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.outfit(
                                  fontSize: 12,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Text(
                        '₹${item.price.toStringAsFixed(0)}',
                        style: GoogleFonts.outfit(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: theme.primaryColor,
                        ),
                      ),
                    ],
                  ),
                )),
            const SizedBox(height: 14),
          ],
        );
      }).toList(),
    );
  }

  // ═══════════ AMBIANCE TAB ═══════════
  Widget _buildAmbianceTab(ThemeData theme) {
    final photos = widget.restaurant.ambiancePhotos;
    
    if (photos.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.photo_library_rounded, size: 56, color: Colors.grey.shade300),
            const SizedBox(height: 12),
            Text(
              'No Ambiance Photos',
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.secondary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'This restaurant hasn\'t uploaded any photos yet.',
              style: GoogleFonts.outfit(color: Colors.grey.shade500),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(20),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1,
      ),
      itemCount: photos.length,
      itemBuilder: (context, index) {
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200),
            image: DecorationImage(
              image: NetworkImage(photos[index]),
              fit: BoxFit.cover,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
        );
      },
    );
  }

  // ═══════════ REVIEWS TAB ═══════════
  Widget _buildReviewsTab(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.rate_review_rounded,
              size: 56, color: Colors.grey.shade300),
          const SizedBox(height: 12),
          Text(
            'No reviews yet',
            style: GoogleFonts.outfit(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Be the first to review this restaurant!',
            style: GoogleFonts.outfit(
              fontSize: 13,
              color: Colors.grey.shade400,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Shared Widgets ───
class _GuestButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _GuestButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Icon(icon, size: 22, color: Colors.grey.shade600),
      ),
    );
  }
}

class _ConfirmRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;

  const _ConfirmRow(this.label, this.value, {this.isBold = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RichText(
        text: TextSpan(
          style: GoogleFonts.outfit(
            fontSize: isBold ? 16 : 14,
            color: isBold ? Theme.of(context).primaryColor : Theme.of(context).colorScheme.secondary,
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
          ),
          children: [
            TextSpan(
              text: '$label: ',
              style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.w600),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }
}
