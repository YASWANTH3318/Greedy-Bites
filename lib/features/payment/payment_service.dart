import 'dart:math';

class PaymentService {
  static final _random = Random();

  /// Generate a realistic-looking transaction ID
  static String generateTransactionId() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final prefix = 'TXN';
    final timestamp = DateTime.now().millisecondsSinceEpoch.toString().substring(5);
    final suffix = List.generate(6, (_) => chars[_random.nextInt(chars.length)]).join();
    return '$prefix$timestamp$suffix';
  }

  /// Generate a mock UPI reference number
  static String generateUpiRefNumber() {
    return List.generate(12, (_) => _random.nextInt(10).toString()).join();
  }

  /// Generate a mock bank reference number
  static String generateBankRefNumber() {
    return 'SBIN${List.generate(10, (_) => _random.nextInt(10).toString()).join()}';
  }

  /// Simulate payment processing - returns true for success
  /// In this dummy implementation, any 4-digit or 6-digit PIN is accepted
  static Future<PaymentResult> processPayment({
    required double amount,
    required String method, // 'upi', 'card', 'netbanking'
    required String detail, // UPI ID, card last 4, bank name
  }) async {
    // Simulate network delay (2-3 seconds like real payment)
    await Future.delayed(Duration(milliseconds: 2000 + _random.nextInt(1500)));

    return PaymentResult(
      success: true,
      transactionId: generateTransactionId(),
      upiRefNumber: method == 'upi' ? generateUpiRefNumber() : null,
      bankRefNumber: generateBankRefNumber(),
      amount: amount,
      method: method,
      detail: detail,
      timestamp: DateTime.now(),
    );
  }
}

class PaymentResult {
  final bool success;
  final String transactionId;
  final String? upiRefNumber;
  final String bankRefNumber;
  final double amount;
  final String method;
  final String detail;
  final DateTime timestamp;

  PaymentResult({
    required this.success,
    required this.transactionId,
    this.upiRefNumber,
    required this.bankRefNumber,
    required this.amount,
    required this.method,
    required this.detail,
    required this.timestamp,
  });
}
