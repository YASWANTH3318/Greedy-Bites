import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:greedy_bites/core/constants/env.dart';
import 'package:greedy_bites/features/payment/payment_service.dart';

/// Service that wraps the real Razorpay Flutter SDK
/// Handles payment creation, checkout, and result callbacks
class RazorpayService {
  late Razorpay _razorpay;
  Function(PaymentResult)? _onSuccess;
  Function(String)? _onFailure;

  RazorpayService() {
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  /// Create a Razorpay order via their Orders API
  /// This is required for proper payment tracking
  Future<String?> _createOrder(double amount) async {
    try {
      // Amount must be in paise (smallest currency unit)
      final amountInPaise = (amount * 100).toInt();

      final response = await http.post(
        Uri.parse('https://api.razorpay.com/v1/orders'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization':
              'Basic ${base64Encode(utf8.encode('${Env.razorpayKeyId}:${Env.razorpayKeySecret}'))}',
        },
        body: jsonEncode({
          'amount': amountInPaise,
          'currency': 'INR',
          'receipt': 'receipt_${DateTime.now().millisecondsSinceEpoch}',
          'payment_capture': 1, // Auto-capture payment
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['id'] as String;
      } else {
        debugPrint('Razorpay order creation failed: ${response.body}');
        return null;
      }
    } catch (e) {
      debugPrint('Error creating Razorpay order: $e');
      return null;
    }
  }

  /// Open the Razorpay checkout with real payment
  Future<void> openCheckout({
    required double amount,
    required String restaurantName,
    required String reservationId,
    required int guests,
    required String date,
    required String time,
    required String customerEmail,
    required String customerPhone,
    required Function(PaymentResult) onSuccess,
    required Function(String) onFailure,
  }) async {
    _onSuccess = onSuccess;
    _onFailure = onFailure;

    // Create an order first
    final orderId = await _createOrder(amount);
    if (orderId == null) {
      _onFailure?.call('Could not create payment order. Please try again.');
      return;
    }

    // Amount in paise
    final amountInPaise = (amount * 100).toInt();

    final options = {
      'key': Env.razorpayKeyId,
      'amount': amountInPaise,
      'currency': 'INR',
      'order_id': orderId,
      'name': 'Greedy Bites',
      'description':
          'Table booking at $restaurantName - $guests guests on $date at $time',
      'prefill': {
        'email': customerEmail,
        'contact': customerPhone,
      },
      'theme': {
        'color': '#FF8C00', // Your app's primary orange color
      },
      'notes': {
        'restaurant_name': restaurantName,
        'reservation_id': reservationId,
        'guests': guests.toString(),
        'date': date,
        'time': time,
      },
      // External wallets to show
      'external': {
        'wallets': ['paytm'],
      },
    };

    try {
      _razorpay.open(options);
    } catch (e) {
      debugPrint('Error opening Razorpay checkout: $e');
      _onFailure?.call('Could not open payment gateway. Please try again.');
    }
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) {
    debugPrint('Payment Success: ${response.paymentId}');
    debugPrint('Order ID: ${response.orderId}');
    debugPrint('Signature: ${response.signature}');

    // Create a PaymentResult from the real response
    final result = PaymentResult(
      success: true,
      transactionId: response.paymentId ?? 'N/A',
      upiRefNumber: null,
      bankRefNumber: response.orderId ?? 'N/A',
      amount: 0, // Will be set by the caller
      method: 'razorpay',
      detail: response.paymentId ?? '',
      timestamp: DateTime.now(),
    );

    _onSuccess?.call(result);
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    debugPrint('Payment Error: ${response.code} - ${response.message}');

    String errorMessage;
    switch (response.code) {
      case Razorpay.PAYMENT_CANCELLED:
        errorMessage = 'Payment was cancelled';
        break;
      case Razorpay.NETWORK_ERROR:
        errorMessage = 'Network error. Please check your internet connection.';
        break;
      default:
        errorMessage = response.message ?? 'Payment failed. Please try again.';
    }

    _onFailure?.call(errorMessage);
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    debugPrint('External Wallet: ${response.walletName}');
    // External wallet selected - payment will continue through that app
  }

  /// Dispose the Razorpay instance
  void dispose() {
    _razorpay.clear();
  }
}
