import 'dart:io';
import 'package:greedy_bites/features/customer/data/models/reservation.dart';
import 'package:greedy_bites/features/restaurant/data/models/restaurant.dart';
import 'package:greedy_bites/features/restaurant/data/models/menu_item.dart';
import 'package:greedy_bites/features/blogger/data/models/blog_post.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CustomerRepository {
  final SupabaseClient _supabase;

  CustomerRepository(this._supabase);

  /// Get all approved restaurants
  Future<List<Restaurant>> getApprovedRestaurants() async {
    try {
      final response = await _supabase
          .from('restaurants')
          .select()
          .eq('status', 'approved')
          .order('created_at', ascending: false);
      return (response as List).map((j) => Restaurant.fromJson(j)).toList();
    } catch (e) {
      print('Error fetching approved restaurants: $e');
      return [];
    }
  }

  /// Get menu items for a restaurant
  Future<List<MenuItem>> getRestaurantMenu(String restaurantId) async {
    try {
      final response = await _supabase
          .from('menu_items')
          .select()
          .eq('restaurant_id', restaurantId)
          .eq('is_available', true)
          .order('category');
      return (response as List).map((j) => MenuItem.fromJson(j)).toList();
    } catch (e) {
      print('Error fetching menu: $e');
      return [];
    }
  }

  Future<Reservation?> createReservation(Reservation reservation) async {
    try {
      final response = await _supabase
          .from('reservations')
          .insert(reservation.toJson())
          .select()
          .single();
      return Reservation.fromJson(response);
    } catch (e) {
      print('Error creating reservation: $e');
      
      // Let's write to a local file using dart:io
      try {
        final file = File('C:\\Users\\Yaswa\\Downloads\\Greedy-Bites\\reservation_error.txt');
        file.writeAsStringSync('Error adding reservation: $e');
      } catch (fileError) {
        print('Could not write error: $fileError');
      }
      return null;
    }
  }
  
  /// Update reservation status
  Future<bool> updateReservationStatus(String id, String status) async {
    try {
      await _supabase
          .from('reservations')
          .update({'status': status})
          .eq('id', id);
      return true;
    } catch (e) {
      print('Error updating status: $e');
      return false;
    }
  }

  /// Get user's reservations
  Future<List<Reservation>> getUserReservations(String userId) async {
    try {
      final response = await _supabase
          .from('reservations')
          .select('*, restaurants(name)')
          .eq('user_id', userId)
          .order('created_at', ascending: false);
      return (response as List).map((j) => Reservation.fromJson(j)).toList();
    } catch (e) {
      print('Error fetching reservations: $e');
      return [];
    }
  }

  /// Cancel a reservation
  Future<bool> cancelReservation(String id) async {
    try {
      await _supabase
          .from('reservations')
          .update({'status': 'cancelled'})
          .eq('id', id);
      return true;
    } catch (e) {
      print('Error cancelling reservation: $e');
      return false;
    }
  }

  /// Search restaurants by name or cuisine
  Future<List<Restaurant>> searchRestaurants(String query) async {
    try {
      final response = await _supabase
          .from('restaurants')
          .select()
          .eq('status', 'approved')
          .or('name.ilike.%$query%,cuisine_type.ilike.%$query%,city.ilike.%$query%,tags.ilike.%$query%')
          .order('name');
      return (response as List).map((j) => Restaurant.fromJson(j)).toList();
    } catch (e) {
      print('Error searching restaurants: $e');
      return [];
    }
  }

  /// Get all published blog posts
  Future<List<BlogPost>> getPublishedBlogPosts() async {
    try {
      final response = await _supabase
          .from('blog_posts')
          .select()
          .eq('status', 'published')
          .order('created_at', ascending: false);
      return (response as List).map((j) => BlogPost.fromJson(j)).toList();
    } catch (e) {
      print('Error fetching published blog posts: $e');
      return [];
    }
  }
}
