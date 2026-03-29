class BusinessHours {
  final String? id;
  final String restaurantId;
  final int dayOfWeek; // 0=Monday, 6=Sunday
  final String openTime;
  final String closeTime;
  final bool isClosed;

  BusinessHours({
    this.id,
    required this.restaurantId,
    required this.dayOfWeek,
    required this.openTime,
    required this.closeTime,
    this.isClosed = false,
  });

  factory BusinessHours.fromJson(Map<String, dynamic> json) {
    return BusinessHours(
      id: json['id'] as String?,
      restaurantId: json['restaurant_id'] as String,
      dayOfWeek: json['day_of_week'] as int,
      openTime: json['open_time'] as String,
      closeTime: json['close_time'] as String,
      isClosed: (json['is_closed'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'restaurant_id': restaurantId,
      'day_of_week': dayOfWeek,
      'open_time': openTime,
      'close_time': closeTime,
      'is_closed': isClosed,
    };
  }

  static String dayName(int day) {
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return days[day];
  }

  static List<BusinessHours> defaultHours(String restaurantId) {
    return List.generate(7, (i) => BusinessHours(
      restaurantId: restaurantId,
      dayOfWeek: i,
      openTime: '09:00',
      closeTime: '22:00',
      isClosed: false,
    ));
  }
}
