class Reservation {
  final String? id;
  final String userId;
  final String restaurantId;
  final String date;       // 'YYYY-MM-DD'
  final String time;       // e.g. '5:30 PM'
  final int guests;
  final String? specialRequests;
  final String status;     // 'pending', 'confirmed', 'cancelled', 'completed'
  final DateTime? createdAt;

  // Joined data
  final String? restaurantName;

  Reservation({
    this.id,
    required this.userId,
    required this.restaurantId,
    required this.date,
    required this.time,
    this.guests = 2,
    this.specialRequests,
    this.status = 'pending',
    this.createdAt,
    this.restaurantName,
  });

  factory Reservation.fromJson(Map<String, dynamic> json) {
    // Handle joined restaurant data
    String? restName;
    if (json['restaurants'] != null && json['restaurants'] is Map) {
      restName = json['restaurants']['name'] as String?;
    }

    return Reservation(
      id: json['id'] as String?,
      userId: json['user_id'] as String,
      restaurantId: json['restaurant_id'] as String,
      date: json['date'] as String,
      time: json['time'] as String,
      guests: (json['guests'] as int?) ?? 2,
      specialRequests: json['special_requests'] as String?,
      status: (json['status'] as String?) ?? 'pending',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
      restaurantName: restName,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'restaurant_id': restaurantId,
      'date': date,
      'time': time,
      'guests': guests,
      'special_requests': specialRequests,
      'status': status,
    };
  }

  String get statusLabel {
    switch (status) {
      case 'accepted':
        return 'Payment Pending';
      case 'confirmed':
        return 'Confirmed';
      case 'cancelled':
        return 'Cancelled';
      case 'completed':
        return 'Completed';
      default:
        return 'Pending';
    }
  }

  bool get isPending => status == 'pending';
  bool get isAccepted => status == 'accepted';
  bool get isConfirmed => status == 'confirmed';
  bool get isCancelled => status == 'cancelled';

  /// Calculate the total amount payable for this reservation
  /// Table fee: ₹15 per guest (₹7 to restaurant, ₹8 to admin) + Pre-order advance
  double get payableAmount {
    double amount = guests * 15.0;
    if (specialRequests != null && specialRequests!.contains('Advance paid:')) {
      final match = RegExp(r'Advance paid: ₹(\d+)').firstMatch(specialRequests!);
      if (match != null) {
        amount += double.tryParse(match.group(1)!) ?? 0;
      }
    }
    return amount;
  }
}
