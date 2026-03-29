import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:greedy_bites/features/auth/presentation/providers/auth_provider.dart';
import 'package:greedy_bites/features/restaurant/data/menu_repository.dart';
import 'package:greedy_bites/features/restaurant/data/models/menu_item.dart';
import 'package:greedy_bites/features/restaurant/data/models/business_hours.dart';

// Repository providers
final menuRepositoryProvider = Provider<MenuRepository>((ref) {
  final supabase = ref.watch(supabaseClientProvider);
  return MenuRepository(supabase);
});

final businessHoursRepositoryProvider = Provider<BusinessHoursRepository>((ref) {
  final supabase = ref.watch(supabaseClientProvider);
  return BusinessHoursRepository(supabase);
});

// Menu state
class MenuState {
  final List<MenuItem> items;
  final bool isLoading;
  final String? error;

  MenuState({this.items = const [], this.isLoading = false, this.error});

  MenuState copyWith({List<MenuItem>? items, bool? isLoading, String? error}) {
    return MenuState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  Map<String, List<MenuItem>> get groupedByCategory {
    final map = <String, List<MenuItem>>{};
    for (final item in items) {
      map.putIfAbsent(item.category, () => []).add(item);
    }
    return map;
  }
}

// Menu Controller
final menuControllerProvider =
    NotifierProvider<MenuController, MenuState>(() => MenuController());

class MenuController extends Notifier<MenuState> {
  late final MenuRepository _repository;

  @override
  MenuState build() {
    _repository = ref.watch(menuRepositoryProvider);
    return MenuState();
  }

  Future<void> loadMenuItems(String restaurantId) async {
    state = state.copyWith(isLoading: true);
    try {
      final items = await _repository.getMenuItems(restaurantId);
      state = state.copyWith(items: items, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<bool> addMenuItem(MenuItem item) async {
    try {
      await _repository.addMenuItem(item);
      await loadMenuItems(item.restaurantId);
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<bool> updateMenuItem(String id, Map<String, dynamic> updates, String restaurantId) async {
    try {
      await _repository.updateMenuItem(id, updates);
      await loadMenuItems(restaurantId);
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<bool> deleteMenuItem(String id, String restaurantId) async {
    try {
      await _repository.deleteMenuItem(id);
      await loadMenuItems(restaurantId);
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<bool> toggleAvailability(String id, bool isAvailable, String restaurantId) async {
    try {
      await _repository.toggleAvailability(id, isAvailable);
      await loadMenuItems(restaurantId);
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }
}

// Business Hours state
class BusinessHoursState {
  final List<BusinessHours> hours;
  final bool isLoading;
  final String? error;

  BusinessHoursState({this.hours = const [], this.isLoading = false, this.error});
}

final businessHoursControllerProvider =
    NotifierProvider<BusinessHoursController, BusinessHoursState>(
        () => BusinessHoursController());

class BusinessHoursController extends Notifier<BusinessHoursState> {
  late final BusinessHoursRepository _repository;

  @override
  BusinessHoursState build() {
    _repository = ref.watch(businessHoursRepositoryProvider);
    return BusinessHoursState();
  }

  Future<void> loadHours(String restaurantId) async {
    state = BusinessHoursState(isLoading: true);
    try {
      var hours = await _repository.getBusinessHours(restaurantId);
      if (hours.isEmpty) {
        hours = BusinessHours.defaultHours(restaurantId);
      }
      state = BusinessHoursState(hours: hours);
    } catch (e) {
      state = BusinessHoursState(error: e.toString());
    }
  }

  Future<bool> saveHours(List<BusinessHours> hours) async {
    try {
      await _repository.upsertBusinessHours(hours);
      state = BusinessHoursState(hours: hours);
      return true;
    } catch (e) {
      state = BusinessHoursState(hours: hours, error: e.toString());
      return false;
    }
  }
}
