import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:greedy_bites/features/payment/payment_service.dart';
import 'package:greedy_bites/features/payment/payment_success_screen.dart';
import 'package:greedy_bites/features/payment/upi_pin_sheet.dart';

class PaymentCheckoutScreen extends StatefulWidget {
  final double amount;
  final String restaurantName;
  final String reservationId;
  final int guests;
  final String date;
  final String time;

  const PaymentCheckoutScreen({
    super.key,
    required this.amount,
    required this.restaurantName,
    required this.reservationId,
    required this.guests,
    required this.date,
    required this.time,
  });

  @override
  State<PaymentCheckoutScreen> createState() => _PaymentCheckoutScreenState();
}

class _PaymentCheckoutScreenState extends State<PaymentCheckoutScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _selectedUpiApp = -1;
  final _upiIdController = TextEditingController();
  final _cardNumberController = TextEditingController();
  final _cardExpiryController = TextEditingController();
  final _cardCvvController = TextEditingController();
  final _cardNameController = TextEditingController();
  int _selectedBank = -1;
  bool _isProcessing = false;

  final List<Map<String, dynamic>> _upiApps = [
    {'name': 'Google Pay', 'icon': Icons.g_mobiledata_rounded, 'color': const Color(0xFF4285F4), 'upi': 'googlepay'},
    {'name': 'PhonePe', 'icon': Icons.phone_android_rounded, 'color': const Color(0xFF5F259F), 'upi': 'phonepe'},
    {'name': 'Paytm', 'icon': Icons.account_balance_wallet_rounded, 'color': const Color(0xFF00BAF2), 'upi': 'paytm'},
    {'name': 'BHIM', 'icon': Icons.currency_rupee_rounded, 'color': const Color(0xFF00695C), 'upi': 'bhim'},
  ];

  final List<Map<String, dynamic>> _banks = [
    {'name': 'State Bank of India', 'code': 'SBI'},
    {'name': 'HDFC Bank', 'code': 'HDFC'},
    {'name': 'ICICI Bank', 'code': 'ICICI'},
    {'name': 'Axis Bank', 'code': 'AXIS'},
    {'name': 'Kotak Mahindra Bank', 'code': 'KOTAK'},
    {'name': 'Punjab National Bank', 'code': 'PNB'},
    {'name': 'Bank of Baroda', 'code': 'BOB'},
    {'name': 'Union Bank of India', 'code': 'UNION'},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _upiIdController.dispose();
    _cardNumberController.dispose();
    _cardExpiryController.dispose();
    _cardCvvController.dispose();
    _cardNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: Stack(
        children: [
          Column(
            children: [
              // ─── Razorpay-style Header ───
              _buildHeader(),

              // ─── Order Summary ───
              _buildOrderSummary(),

              // ─── Payment Method Tabs ───
              Container(
                margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: TabBar(
                  controller: _tabController,
                  labelColor: const Color(0xFF072654),
                  unselectedLabelColor: Colors.grey.shade500,
                  indicatorColor: const Color(0xFF2B70C9),
                  indicatorWeight: 3,
                  indicatorSize: TabBarIndicatorSize.label,
                  dividerColor: Colors.transparent,
                  labelStyle: GoogleFonts.outfit(
                      fontSize: 13, fontWeight: FontWeight.w600),
                  unselectedLabelStyle: GoogleFonts.outfit(fontSize: 13),
                  tabs: const [
                    Tab(
                      icon: Icon(Icons.qr_code_rounded, size: 20),
                      text: 'UPI',
                    ),
                    Tab(
                      icon: Icon(Icons.credit_card_rounded, size: 20),
                      text: 'Card',
                    ),
                    Tab(
                      icon: Icon(Icons.account_balance_rounded, size: 20),
                      text: 'Net Banking',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // ─── Tab Content ───
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildUpiTab(),
                    _buildCardTab(),
                    _buildNetBankingTab(),
                  ],
                ),
              ),
            ],
          ),

          // ─── Processing Overlay ───
          if (_isProcessing) _buildProcessingOverlay(),
        ],
      ),
    );
  }

  // ═════════ HEADER ═════════
  Widget _buildHeader() {
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 8,
        left: 16,
        right: 16,
        bottom: 16,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF072654), Color(0xFF0E3D7E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: _isProcessing ? null : () => Navigator.of(context).pop(false),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.close_rounded,
                      color: Colors.white, size: 20),
                ),
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    widget.restaurantName,
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      color: Colors.white70,
                    ),
                  ),
                  Text(
                    '₹${widget.amount.toStringAsFixed(2)}',
                    style: GoogleFonts.outfit(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Icon(Icons.lock_rounded,
                  size: 12, color: Colors.white.withOpacity(0.5)),
              const SizedBox(width: 4),
              Text(
                'Secured Payment',
                style: GoogleFonts.outfit(
                  fontSize: 11,
                  color: Colors.white.withOpacity(0.5),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ═════════ ORDER SUMMARY ═════════
  Widget _buildOrderSummary() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF0E0),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.restaurant_rounded,
                color: Color(0xFFE67E22), size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Table Reservation',
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF072654),
                  ),
                ),
                Text(
                  '${widget.guests} guests • ${widget.date} • ${widget.time}',
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    color: Colors.grey.shade500,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '₹${widget.amount.toStringAsFixed(0)}',
            style: GoogleFonts.outfit(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF072654),
            ),
          ),
        ],
      ),
    );
  }

  // ═════════ UPI TAB ═════════
  Widget _buildUpiTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // UPI Apps
          Text(
            'Pay using UPI App',
            style: GoogleFonts.outfit(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF072654),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: List.generate(_upiApps.length, (index) {
                final app = _upiApps[index];
                final isSelected = _selectedUpiApp == index;
                return Column(
                  children: [
                    InkWell(
                      onTap: () => setState(() => _selectedUpiApp = index),
                      borderRadius: BorderRadius.circular(10),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            vertical: 10, horizontal: 4),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: (app['color'] as Color)
                                    .withOpacity(0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(app['icon'] as IconData,
                                  color: app['color'] as Color, size: 22),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                app['name'] as String,
                                style: GoogleFonts.outfit(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: const Color(0xFF072654),
                                ),
                              ),
                            ),
                            Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected
                                      ? const Color(0xFF2B70C9)
                                      : Colors.grey.shade300,
                                  width: 2,
                                ),
                                color: isSelected
                                    ? const Color(0xFF2B70C9)
                                    : Colors.transparent,
                              ),
                              child: isSelected
                                  ? const Icon(Icons.check_rounded,
                                      color: Colors.white, size: 14)
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (index < _upiApps.length - 1)
                      Divider(
                          color: Colors.grey.shade100, height: 1),
                  ],
                );
              }),
            ),
          ),
          const SizedBox(height: 20),

          // Or enter UPI ID
          Row(
            children: [
              Expanded(child: Divider(color: Colors.grey.shade300)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'OR',
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade400,
                  ),
                ),
              ),
              Expanded(child: Divider(color: Colors.grey.shade300)),
            ],
          ),
          const SizedBox(height: 20),

          Text(
            'Enter UPI ID',
            style: GoogleFonts.outfit(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF072654),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TextFormField(
              controller: _upiIdController,
              style: GoogleFonts.outfit(fontSize: 15),
              decoration: InputDecoration(
                hintText: 'yourname@upi',
                hintStyle:
                    GoogleFonts.outfit(color: Colors.grey.shade400),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 16),
                prefixIcon: Icon(Icons.alternate_email_rounded,
                    color: Colors.grey.shade400),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(height: 24),

          // Pay button
          _buildPayButton(
            enabled: _selectedUpiApp >= 0 ||
                _upiIdController.text.contains('@'),
            onPressed: _initiateUpiPayment,
          ),

          const SizedBox(height: 40),
        ],
      ),
    );
  }

  // ═════════ CARD TAB ═════════
  Widget _buildCardTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Card number
            Text('Card Number',
                style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade600)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _cardNumberController,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(16),
                _CardNumberFormatter(),
              ],
              style: GoogleFonts.outfit(fontSize: 16, letterSpacing: 2),
              decoration: _cardInputDecoration(
                'XXXX XXXX XXXX XXXX',
                Icons.credit_card_rounded,
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),

            // Expiry and CVV row
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Expiry',
                          style: GoogleFonts.outfit(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade600)),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _cardExpiryController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(4),
                          _ExpiryFormatter(),
                        ],
                        style: GoogleFonts.outfit(fontSize: 16),
                        decoration:
                            _cardInputDecoration('MM/YY', null),
                        onChanged: (_) => setState(() {}),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('CVV',
                          style: GoogleFonts.outfit(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade600)),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _cardCvvController,
                        keyboardType: TextInputType.number,
                        obscureText: true,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(3),
                        ],
                        style: GoogleFonts.outfit(fontSize: 16),
                        decoration:
                            _cardInputDecoration('•••', null),
                        onChanged: (_) => setState(() {}),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Name on card
            Text('Name on Card',
                style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade600)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _cardNameController,
              textCapitalization: TextCapitalization.characters,
              style: GoogleFonts.outfit(fontSize: 16),
              decoration:
                  _cardInputDecoration('CARDHOLDER NAME', null),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 24),

            _buildPayButton(
              enabled: _cardNumberController.text.replaceAll(' ', '').length == 16 &&
                  _cardExpiryController.text.length == 5 &&
                  _cardCvvController.text.length == 3 &&
                  _cardNameController.text.isNotEmpty,
              onPressed: _initiateCardPayment,
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _cardInputDecoration(String hint, IconData? icon) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.outfit(
          color: Colors.grey.shade300, fontSize: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide:
            const BorderSide(color: Color(0xFF2B70C9), width: 1.5),
      ),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      suffixIcon:
          icon != null ? Icon(icon, color: Colors.grey.shade400) : null,
    );
  }

  // ═════════ NET BANKING TAB ═════════
  Widget _buildNetBankingTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Select your Bank',
            style: GoogleFonts.outfit(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF072654),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: List.generate(_banks.length, (index) {
                final bank = _banks[index];
                final isSelected = _selectedBank == index;
                return Column(
                  children: [
                    InkWell(
                      onTap: () =>
                          setState(() => _selectedBank = index),
                      borderRadius: BorderRadius.circular(
                          index == 0 ? 14 : (index == _banks.length - 1 ? 14 : 0)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            vertical: 14, horizontal: 16),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE3F0FF),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Center(
                                child: Text(
                                  bank['code'] as String,
                                  style: GoogleFonts.outfit(
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF2B70C9),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                bank['name'] as String,
                                style: GoogleFonts.outfit(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: const Color(0xFF072654),
                                ),
                              ),
                            ),
                            Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected
                                      ? const Color(0xFF2B70C9)
                                      : Colors.grey.shade300,
                                  width: 2,
                                ),
                                color: isSelected
                                    ? const Color(0xFF2B70C9)
                                    : Colors.transparent,
                              ),
                              child: isSelected
                                  ? const Icon(Icons.check_rounded,
                                      color: Colors.white, size: 14)
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (index < _banks.length - 1)
                      Divider(
                          color: Colors.grey.shade100,
                          height: 1,
                          indent: 66),
                  ],
                );
              }),
            ),
          ),
          const SizedBox(height: 24),

          _buildPayButton(
            enabled: _selectedBank >= 0,
            onPressed: _initiateNetBankingPayment,
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  // ═════════ PAY BUTTON ═════════
  Widget _buildPayButton({
    required bool enabled,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: enabled ? onPressed : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF2B70C9),
          disabledBackgroundColor:
              const Color(0xFF2B70C9).withOpacity(0.3),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock_rounded, size: 18),
            const SizedBox(width: 10),
            Text(
              'PAY ₹${widget.amount.toStringAsFixed(0)}',
              style: GoogleFonts.outfit(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═════════ PROCESSING OVERLAY ═════════
  Widget _buildProcessingOverlay() {
    return Container(
      color: const Color(0xFF0A1628).withOpacity(0.95),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Animated rings
            SizedBox(
              width: 80,
              height: 80,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 80,
                    height: 80,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: const Color(0xFF2B70C9).withOpacity(0.3),
                    ),
                  ),
                  SizedBox(
                    width: 60,
                    height: 60,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: const Color(0xFF2B70C9).withOpacity(0.6),
                    ),
                  ),
                  const Icon(Icons.currency_rupee_rounded,
                      color: Colors.white, size: 28),
                ],
              ),
            ),
            const SizedBox(height: 32),
            Text(
              'Processing Payment...',
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Please do not close this screen',
              style: GoogleFonts.outfit(
                fontSize: 13,
                color: Colors.white54,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Verifying with your bank...',
              style: GoogleFonts.outfit(
                fontSize: 12,
                color: Colors.white38,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═════════ PAYMENT HANDLERS ═════════

  void _initiateUpiPayment() async {
    HapticFeedback.mediumImpact();

    String upiId;
    String bankName;

    if (_selectedUpiApp >= 0) {
      upiId = '${_upiApps[_selectedUpiApp]['upi']}@upi';
      bankName = _upiApps[_selectedUpiApp]['name'] as String;
    } else {
      upiId = _upiIdController.text.trim();
      bankName = 'UPI Payment';
    }

    // Show UPI PIN bottom sheet
    final pinResult = await UpiPinSheet.show(
      context,
      amount: widget.amount,
      upiId: upiId,
      bankName: bankName,
      onSuccess: () {},
    );

    if (pinResult == true && mounted) {
      _processPayment('upi', upiId);
    }
  }

  void _initiateCardPayment() async {
    HapticFeedback.mediumImpact();
    final last4 = _cardNumberController.text.replaceAll(' ', '');
    final cardDetail = '****${last4.substring(last4.length - 4)}';
    _processPayment('card', cardDetail);
  }

  void _initiateNetBankingPayment() async {
    HapticFeedback.mediumImpact();
    final bankName = _banks[_selectedBank]['name'] as String;
    _processPayment('netbanking', bankName);
  }

  void _processPayment(String method, String detail) async {
    setState(() => _isProcessing = true);

    final result = await PaymentService.processPayment(
      amount: widget.amount,
      method: method,
      detail: detail,
    );

    if (!mounted) return;

    setState(() => _isProcessing = false);

    if (result.success) {
      // Navigate to success screen
      await Navigator.of(context).push<bool>(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => PaymentSuccessScreen(
            result: result,
            restaurantName: widget.restaurantName,
          ),
          transitionsBuilder: (_, animation, __, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 300),
        ),
      );

      if (mounted) {
        Navigator.of(context).pop(true); // Return success to caller
      }
    }
  }
}

// ═══════════ FORMATTERS ═══════════

class _CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final text = newValue.text.replaceAll(' ', '');
    final buffer = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(text[i]);
    }
    return TextEditingValue(
      text: buffer.toString(),
      selection: TextSelection.collapsed(offset: buffer.length),
    );
  }
}

class _ExpiryFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final text = newValue.text.replaceAll('/', '');
    final buffer = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      if (i == 2) buffer.write('/');
      buffer.write(text[i]);
    }
    return TextEditingValue(
      text: buffer.toString(),
      selection: TextSelection.collapsed(offset: buffer.length),
    );
  }
}
