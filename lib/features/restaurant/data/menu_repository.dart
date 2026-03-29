import 'package:greedy_bites/features/restaurant/data/models/menu_item.dart';
import 'package:greedy_bites/features/restaurant/data/models/business_hours.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MenuRepository {
  final SupabaseClient _supabase;

  MenuRepository(this._supabase);

  Future<List<MenuItem>> getMenuItems(String restaurantId) async {
    try {
      final response = await _supabase
          .from('menu_items')
          .select()
          .eq('restaurant_id', restaurantId)
          .order('category')
          .order('name');
      return (response as List).map((j) => MenuItem.fromJson(j)).toList();
    } catch (e) {
      print('Error fetching menu items: $e');
      return [];
    }
  }

  Future<MenuItem> addMenuItem(MenuItem item) async {
    final response = await _supabase
        .from('menu_items')
        .insert(item.toJson())
        .select()
        .single();
    return MenuItem.fromJson(response);
  }

  Future<MenuItem> updateMenuItem(String id, Map<String, dynamic> updates) async {
    final response = await _supabase
        .from('menu_items')
        .update(updates)
        .eq('id', id)
        .select()
        .single();
    return MenuItem.fromJson(response);
  }

  Future<void> deleteMenuItem(String id) async {
    await _supabase.from('menu_items').delete().eq('id', id);
  }

  Future<void> toggleAvailability(String id, bool isAvailable) async {
    await _supabase
        .from('menu_items')
        .update({'is_available': isAvailable})
        .eq('id', id);
  }

  Future<int> getMenuItemCount(String restaurantId) async {
    try {
      final response = await _supabase
          .from('menu_items')
          .select('id')
          .eq('restaurant_id', restaurantId);
      return (response as List).length;
    } catch (e) {
      return 0;
    }
  }
}

class BusinessHoursRepository {
  final SupabaseClient _supabase;

  BusinessHoursRepository(this._supabase);

  Future<List<BusinessHours>> getBusinessHours(String restaurantId) async {
    try {
      final response = await _supabase
          .from('business_hours')
          .select()
          .eq('restaurant_id', restaurantId)
          .order('day_of_week');
      return (response as List).map((j) => BusinessHours.fromJson(j)).toList();
    } catch (e) {
      print('Error fetching business hours: $e');
      return [];
    }
  }

  Future<void> saveBusinessHours(List<BusinessHours> hours) async {
    for (final h in hours) {
      if (h.id != null) {
        await _supabase
            .from('business_hours')
            .update(h.toJson())
            .eq('id', h.id!);
      } else {
        await _supabase
            .from('business_hours')
            .insert(h.toJson());
      }
    }
  }

  Future<void> upsertBusinessHours(List<BusinessHours> hours) async {
    for (final h in hours) {
      await _supabase.from('business_hours').upsert({
        ...h.toJson(),
        if (h.id != null) 'id': h.id,
      });
    }
  }
}
