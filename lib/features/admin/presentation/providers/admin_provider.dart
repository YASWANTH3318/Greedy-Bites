import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:greedy_bites/features/restaurant/data/models/restaurant.dart';
import 'package:greedy_bites/features/restaurant/data/restaurant_repository.dart';
import 'package:greedy_bites/features/restaurant/presentation/providers/restaurant_provider.dart';

// State for admin panel
class AdminState {
  final List<Restaurant> pendingRestaurants;
  final List<Restaurant> approvedRestaurants;
  final List<Restaurant> rejectedRestaurants;
  final bool isLoading;
  final String? error;

  AdminState({
    this.pendingRestaurants = const [],
    this.approvedRestaurants = const [],
    this.rejectedRestaurants = const [],
    this.isLoading = false,
    this.error,
  });

  AdminState copyWith({
    List<Restaurant>? pendingRestaurants,
    List<Restaurant>? approvedRestaurants,
    List<Restaurant>? rejectedRestaurants,
    bool? isLoading,
    String? error,
  }) {
    return AdminState(
      pendingRestaurants: pendingRestaurants ?? this.pendingRestaurants,
      approvedRestaurants: approvedRestaurants ?? this.approvedRestaurants,
      rejectedRestaurants: rejectedRestaurants ?? this.rejectedRestaurants,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

final adminControllerProvider =
    NotifierProvider<AdminController, AdminState>(() {
  return AdminController();
});

class AdminController extends Notifier<AdminState> {
  late final RestaurantRepository _repository;

  @override
  AdminState build() {
    _repository = ref.watch(restaurantRepositoryProvider);
    return AdminState();
  }

  Future<void> loadAllRestaurants() async {
    state = state.copyWith(isLoading: true);
    try {
      // Fetch all three status lists in parallel
      final results = await Future.wait([
        _repository.getRestaurantsByStatus('pending'),
        _repository.getRestaurantsByStatus('approved'),
        _repository.getRestaurantsByStatus('rejected'),
      ]);

      state = state.copyWith(
        pendingRestaurants: results[0],
        approvedRestaurants: results[1],
        rejectedRestaurants: results[2],
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<bool> approveRestaurant(String id) async {
    try {
      await _repository.updateRestaurantStatus(id, 'approved');
      await loadAllRestaurants(); // Refresh lists
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<bool> rejectRestaurant(String id) async {
    try {
      await _repository.updateRestaurantStatus(id, 'rejected');
      await loadAllRestaurants(); // Refresh lists
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }
}
