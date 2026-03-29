import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:greedy_bites/features/auth/presentation/providers/auth_provider.dart';
import 'package:greedy_bites/features/restaurant/data/models/restaurant.dart';
import 'package:greedy_bites/features/restaurant/data/restaurant_repository.dart';

// Provider for RestaurantRepository
final restaurantRepositoryProvider = Provider<RestaurantRepository>((ref) {
  final supabase = ref.watch(supabaseClientProvider);
  return RestaurantRepository(supabase);
});

// State class for restaurant
class RestaurantState {
  final Restaurant? restaurant;
  final bool isLoading;
  final String? error;
  final bool isRegistered;

  RestaurantState({
    this.restaurant,
    this.isLoading = false,
    this.error,
    this.isRegistered = false,
  });

  RestaurantState copyWith({
    Restaurant? restaurant,
    bool? isLoading,
    String? error,
    bool? isRegistered,
  }) {
    return RestaurantState(
      restaurant: restaurant ?? this.restaurant,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      isRegistered: isRegistered ?? this.isRegistered,
    );
  }
}

// Controller
final restaurantControllerProvider =
    NotifierProvider<RestaurantController, RestaurantState>(() {
  return RestaurantController();
});

class RestaurantController extends Notifier<RestaurantState> {
  late final RestaurantRepository _repository;

  @override
  RestaurantState build() {
    _repository = ref.watch(restaurantRepositoryProvider);
    return RestaurantState();
  }

  Future<void> loadRestaurant() async {
    final user = ref.read(authControllerProvider).user;
    if (user == null) return;

    state = state.copyWith(isLoading: true);
    try {
      final restaurant = await _repository.getRestaurantByOwner(user.id);
      state = state.copyWith(
        restaurant: restaurant,
        isRegistered: restaurant != null,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<bool> registerRestaurant(Restaurant restaurant) async {
    state = state.copyWith(isLoading: true);
    try {
      final created = await _repository.registerRestaurant(restaurant);
      state = state.copyWith(
        restaurant: created,
        isRegistered: true,
        isLoading: false,
      );
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> updateRestaurant(Map<String, dynamic> updates) async {
    if (state.restaurant?.id == null) return false;
    state = state.copyWith(isLoading: true);
    try {
      final updated =
          await _repository.updateRestaurant(state.restaurant!.id!, updates);
      state = state.copyWith(
        restaurant: updated,
        isLoading: false,
      );
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }
}
