class Restaurant {
  final String? id;
  final String ownerId;
  final String name;
  final String ownerName;
  final String email;
  final String phone;
  final String address;
  final String city;
  final String state;
  final String pinCode;
  final double? latitude;
  final double? longitude;
  final String status;
  final DateTime? createdAt;

  // Customer-facing fields
  final String cuisineType;
  final String description;
  final String? imageUrl;
  final List<String> ambiancePhotos;
  final List<String> tags;
  final double rating;
  final String deliveryTime;

  // Bank/Payout details (for Razorpay Route)
  final String? bankAccountName;
  final String? bankAccountNumber;
  final String? bankIfscCode;
  final String? bankUpiId;

  Restaurant({
    this.id,
    required this.ownerId,
    required this.name,
    required this.ownerName,
    required this.email,
    required this.phone,
    required this.address,
    required this.city,
    required this.state,
    required this.pinCode,
    this.latitude,
    this.longitude,
    this.status = 'pending',
    this.createdAt,
    this.cuisineType = '',
    this.description = '',
    this.imageUrl,
    this.ambiancePhotos = const [],
    this.tags = const [],
    this.rating = 0.0,
    this.deliveryTime = '30-45 min',
    this.bankAccountName,
    this.bankAccountNumber,
    this.bankIfscCode,
    this.bankUpiId,
  });

  factory Restaurant.fromJson(Map<String, dynamic> json) {
    // Parse strings or lists into List<String>
    List<String> parseList(dynamic value) {
      if (value == null) return [];
      if (value is List) return value.map((e) => e.toString()).toList();
      if (value is String) {
        if (value.isEmpty || value == '[]') return [];
        return value.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
      }
      return [];
    }

    return Restaurant(
      id: json['id'] as String?,
      ownerId: json['owner_id'] as String,
      name: json['name'] as String,
      ownerName: (json['owner_name'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      phone: (json['phone'] as String?) ?? '',
      address: (json['address'] as String?) ?? (json['shop_no'] as String?) ?? '',
      city: (json['city'] as String?) ?? '',
      state: (json['state'] as String?) ?? '',
      pinCode: (json['pin_code'] as String?) ?? '',
      latitude: json['latitude'] != null
          ? (json['latitude'] as num).toDouble()
          : null,
      longitude: json['longitude'] != null
          ? (json['longitude'] as num).toDouble()
          : null,
      status: (json['status'] as String?) ?? 'pending',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
      cuisineType: (json['cuisine_type'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      imageUrl: json['image_url'] as String?,
      ambiancePhotos: parseList(json['ambiance_photos']),
      tags: parseList(json['tags']),
      rating: json['rating'] != null
          ? (json['rating'] as num).toDouble()
          : 0.0,
      deliveryTime: (json['delivery_time'] as String?) ?? '30-45 min',
      bankAccountName: json['bank_account_name'] as String?,
      bankAccountNumber: json['bank_account_number'] as String?,
      bankIfscCode: json['bank_ifsc_code'] as String?,
      bankUpiId: json['bank_upi_id'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'owner_id': ownerId,
      'name': name,
      'owner_name': ownerName,
      'email': email,
      'phone': phone,
      'shop_no': address, // unified field
      'colony': '', // blank fallback to satisfy legacy DB not-null constraint
      'city': city,
      'state': state,
      'pin_code': pinCode,
      'latitude': latitude,
      'longitude': longitude,
      'status': status,
      if (bankAccountName != null) 'bank_account_name': bankAccountName,
      if (bankAccountNumber != null) 'bank_account_number': bankAccountNumber,
      if (bankIfscCode != null) 'bank_ifsc_code': bankIfscCode,
      if (bankUpiId != null) 'bank_upi_id': bankUpiId,
      // Temporarily disabled customer-facing fields from DB inserts to prevent schema cache errors
      // 'cuisine_type': cuisineType,
      // 'description': description,
      // 'image_url': imageUrl,
      // 'tags': tags.join(','),
      // 'rating': rating,
      // 'delivery_time': deliveryTime,
      if (ambiancePhotos.isNotEmpty) 'ambiance_photos': ambiancePhotos.join(','),
    };
  }

  Restaurant copyWith({
    String? id,
    String? ownerId,
    String? name,
    String? ownerName,
    String? email,
    String? phone,
    String? address,
    String? city,
    String? state,
    String? pinCode,
    double? latitude,
    double? longitude,
    String? status,
    DateTime? createdAt,
    String? cuisineType,
    String? description,
    String? imageUrl,
    List<String>? ambiancePhotos,
    List<String>? tags,
    double? rating,
    String? deliveryTime,
    String? bankAccountName,
    String? bankAccountNumber,
    String? bankIfscCode,
    String? bankUpiId,
  }) {
    return Restaurant(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      name: name ?? this.name,
      ownerName: ownerName ?? this.ownerName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      city: city ?? this.city,
      state: state ?? this.state,
      pinCode: pinCode ?? this.pinCode,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      cuisineType: cuisineType ?? this.cuisineType,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      ambiancePhotos: ambiancePhotos ?? this.ambiancePhotos,
      tags: tags ?? this.tags,
      rating: rating ?? this.rating,
      deliveryTime: deliveryTime ?? this.deliveryTime,
      bankAccountName: bankAccountName ?? this.bankAccountName,
      bankAccountNumber: bankAccountNumber ?? this.bankAccountNumber,
      bankIfscCode: bankIfscCode ?? this.bankIfscCode,
      bankUpiId: bankUpiId ?? this.bankUpiId,
    );
  }

  String get fullAddress =>
      '$address, $city, $state - $pinCode';

  String get statusLabel {
    switch (status) {
      case 'approved':
        return 'APPROVED';
      case 'rejected':
        return 'REJECTED';
      default:
        return 'PENDING';
    }
  }

  bool get isPending => status == 'pending';
  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';

  String get displayCuisine {
    if (cuisineType.isNotEmpty) return cuisineType;
    if (tags.isNotEmpty) return tags.first;
    return 'Multi-Cuisine';
  }
}
