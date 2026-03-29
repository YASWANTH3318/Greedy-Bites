import 'package:greedy_bites/features/restaurant/data/models/restaurant.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RestaurantRepository {
  final SupabaseClient _supabase;

  RestaurantRepository(this._supabase);

  /// Register a new restaurant (status defaults to 'pending')
  Future<Restaurant> registerRestaurant(Restaurant restaurant) async {
    final response = await _supabase
        .from('restaurants')
        .insert(restaurant.toJson())
        .select()
        .single();
    return Restaurant.fromJson(response);
  }

  /// Get restaurant by owner ID
  Future<Restaurant?> getRestaurantByOwner(String ownerId) async {
    try {
      final response = await _supabase
          .from('restaurants')
          .select()
          .eq('owner_id', ownerId)
          .maybeSingle();

      if (response == null) return null;
      return Restaurant.fromJson(response);
    } catch (e) {
      print('Error fetching restaurant: $e');
      return null;
    }
  }

  /// Get all restaurants by status (for admin panel)
  Future<List<Restaurant>> getRestaurantsByStatus(String status) async {
    try {
      final response = await _supabase
          .from('restaurants')
          .select()
          .eq('status', status)
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => Restaurant.fromJson(json))
          .toList();
    } catch (e) {
      print('Error fetching restaurants by status: $e');
      return [];
    }
  }

  /// Get all restaurants (for admin)
  Future<List<Restaurant>> getAllRestaurants() async {
    try {
      final response = await _supabase
          .from('restaurants')
          .select()
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => Restaurant.fromJson(json))
          .toList();
    } catch (e) {
      print('Error fetching all restaurants: $e');
      return [];
    }
  }

  /// Update restaurant status (approve / reject)
  Future<Restaurant> updateRestaurantStatus(String id, String status) async {
    final response = await _supabase
        .from('restaurants')
        .update({
          'status': status,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', id)
        .select()
        .single();
    return Restaurant.fromJson(response);
  }

  /// Update restaurant details
  Future<Restaurant> updateRestaurant(
      String id, Map<String, dynamic> updates) async {
    updates['updated_at'] = DateTime.now().toIso8601String();
    final response = await _supabase
        .from('restaurants')
        .update(updates)
        .eq('id', id)
        .select()
        .single();
    return Restaurant.fromJson(response);
  }

  /// Delete restaurant
  Future<void> deleteRestaurant(String id) async {
    await _supabase.from('restaurants').delete().eq('id', id);
  }
}
