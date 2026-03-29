import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:greedy_bites/core/services/location_service.dart';
import 'package:greedy_bites/features/auth/presentation/providers/auth_provider.dart';
import 'package:greedy_bites/features/customer/data/customer_repository.dart';
import 'package:greedy_bites/features/customer/data/models/reservation.dart';
import 'package:greedy_bites/features/restaurant/data/models/restaurant.dart';
import 'package:greedy_bites/features/restaurant/data/models/menu_item.dart';
import 'package:greedy_bites/features/blogger/data/models/blog_post.dart';

// Repository provider
final customerRepositoryProvider = Provider<CustomerRepository>((ref) {
  final supabase = ref.watch(supabaseClientProvider);
  return CustomerRepository(supabase);
});

// ─── Customer Home State ───
class CustomerState {
  final List<Restaurant> allRestaurants;
  final List<Restaurant> nearbyRestaurants;
  final List<Restaurant> featuredRestaurants;
  final Position? userPosition;
  final bool isLoading;
  final bool locationEnabled;
  final String? error;
  final String searchQuery;
  final List<Restaurant> searchResults;
  final String? selectedCategory; // 'veg', 'non-veg', or null for all
  final List<BlogPost> blogPosts;

  CustomerState({
    this.allRestaurants = const [],
    this.nearbyRestaurants = const [],
    this.featuredRestaurants = const [],
    this.userPosition,
    this.isLoading = false,
    this.locationEnabled = false,
    this.error,
    this.searchQuery = '',
    this.searchResults = const [],
    this.selectedCategory,
    this.blogPosts = const [],
  });

  CustomerState copyWith({
    List<Restaurant>? allRestaurants,
    List<Restaurant>? nearbyRestaurants,
    List<Restaurant>? featuredRestaurants,
    Position? userPosition,
    bool? isLoading,
    bool? locationEnabled,
    String? error,
    String? searchQuery,
    List<Restaurant>? searchResults,
    String? selectedCategory,
    List<BlogPost>? blogPosts,
  }) {
    return CustomerState(
      allRestaurants: allRestaurants ?? this.allRestaurants,
      nearbyRestaurants: nearbyRestaurants ?? this.nearbyRestaurants,
      featuredRestaurants: featuredRestaurants ?? this.featuredRestaurants,
      userPosition: userPosition ?? this.userPosition,
      isLoading: isLoading ?? this.isLoading,
      locationEnabled: locationEnabled ?? this.locationEnabled,
      error: error,
      searchQuery: searchQuery ?? this.searchQuery,
      searchResults: searchResults ?? this.searchResults,
      selectedCategory: selectedCategory,
      blogPosts: blogPosts ?? this.blogPosts,
    );
  }
}

final customerControllerProvider =
    NotifierProvider<CustomerController, CustomerState>(
        () => CustomerController());

class CustomerController extends Notifier<CustomerState> {
  late final CustomerRepository _repository;

  @override
  CustomerState build() {
    _repository = ref.watch(customerRepositoryProvider);
    return CustomerState();
  }

  Future<void> loadRestaurants() async {
    state = state.copyWith(isLoading: true);
    try {
      // Start fetching data in parallel
      final results = await Future.wait([
        _repository.getApprovedRestaurants(),
        _repository.getPublishedBlogPosts(),
        LocationService.getCurrentPosition(),
      ]);

      final restaurants = results[0] as List<Restaurant>;
      final blogPosts = results[1] as List<BlogPost>;
      final position = results[2] as Position?;

      List<Restaurant> nearby = [];
      List<Restaurant> featured = restaurants;

      if (position != null) {
        // Filter nearby restaurants (within 30km)
        nearby = restaurants.where((r) {
          if (r.latitude == null || r.longitude == null) return false;
          return LocationService.isWithinRadius(
            position.latitude,
            position.longitude,
            r.latitude!,
            r.longitude!,
            radiusKm: 30.0,
          );
        }).toList();

        // Sort by distance
        nearby.sort((a, b) {
          final distA = LocationService.distanceKm(
              position.latitude, position.longitude, a.latitude!, a.longitude!);
          final distB = LocationService.distanceKm(
              position.latitude, position.longitude, b.latitude!, b.longitude!);
          return distA.compareTo(distB);
        });

        // Featured = all approved, could sort by rating
        featured = List.from(restaurants);
        featured.sort((a, b) => b.rating.compareTo(a.rating));
      }

      state = state.copyWith(
        allRestaurants: restaurants,
        nearbyRestaurants: nearby,
        featuredRestaurants: featured,
        userPosition: position,
        locationEnabled: position != null,
        blogPosts: blogPosts,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> refreshLocation() async {
    final position = await LocationService.getCurrentPosition();
    if (position != null) {
      final nearby = state.allRestaurants.where((r) {
        if (r.latitude == null || r.longitude == null) return false;
        return LocationService.isWithinRadius(
          position.latitude,
          position.longitude,
          r.latitude!,
          r.longitude!,
          radiusKm: 30.0,
        );
      }).toList();

      nearby.sort((a, b) {
        final distA = LocationService.distanceKm(
            position.latitude, position.longitude, a.latitude!, a.longitude!);
        final distB = LocationService.distanceKm(
            position.latitude, position.longitude, b.latitude!, b.longitude!);
        return distA.compareTo(distB);
      });

      state = state.copyWith(
        userPosition: position,
        locationEnabled: true,
        nearbyRestaurants: nearby,
      );
    }
  }

  double? getDistanceToRestaurant(Restaurant r) {
    if (state.userPosition == null ||
        r.latitude == null ||
        r.longitude == null) return null;
    return LocationService.distanceKm(
      state.userPosition!.latitude,
      state.userPosition!.longitude,
      r.latitude!,
      r.longitude!,
    );
  }

  Future<void> searchRestaurants(String query) async {
    if (query.trim().isEmpty) {
      state = state.copyWith(searchQuery: '', searchResults: []);
      return;
    }
    state = state.copyWith(searchQuery: query);
    final results = await _repository.searchRestaurants(query);
    state = state.copyWith(searchResults: results);
  }

  void setCategory(String? category) {
    state = state.copyWith(selectedCategory: category);
  }
}

// ─── Reservation State ───
class ReservationState {
  final List<Reservation> reservations;
  final bool isLoading;
  final String? error;

  ReservationState({
    this.reservations = const [],
    this.isLoading = false,
    this.error,
  });

  ReservationState copyWith({
    List<Reservation>? reservations,
    bool? isLoading,
    String? error,
  }) {
    return ReservationState(
      reservations: reservations ?? this.reservations,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

final reservationControllerProvider =
    NotifierProvider<ReservationController, ReservationState>(
        () => ReservationController());

class ReservationController extends Notifier<ReservationState> {
  late final CustomerRepository _repository;

  @override
  ReservationState build() {
    _repository = ref.watch(customerRepositoryProvider);
    return ReservationState();
  }

  Future<void> loadReservations(String userId) async {
    state = state.copyWith(isLoading: true);
    try {
      final reservations = await _repository.getUserReservations(userId);
      state = state.copyWith(reservations: reservations, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<bool> createReservation(Reservation reservation) async {
    try {
      final result = await _repository.createReservation(reservation);
      if (result != null) {
        await loadReservations(reservation.userId);
        return true;
      }
      return false;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<bool> updateReservationStatus(String id, String status, String userId) async {
    try {
      final success = await _repository.updateReservationStatus(id, status);
      if (success) {
        await loadReservations(userId);
      }
      return success;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<bool> cancelReservation(String id, String userId) async {
    try {
      final success = await _repository.cancelReservation(id);
      if (success) {
        await loadReservations(userId);
      }
      return success;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }
}
