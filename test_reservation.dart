import 'package:supabase/supabase.dart';
import 'package:greedy_bites/core/constants/env.dart';

void main() async {
  final supabaseUrl = Env.supabaseUrl;
  final supabaseKey = Env.supabaseAnonKey;

  final client = SupabaseClient(supabaseUrl, supabaseKey);

  try {
    // 1. Get a user
    final users = await client.from('profiles').select('id').limit(1);
    if (users.isEmpty) { print('No users'); return; }
    final userId = users.first['id'];

    // 2. Get a restaurant
    final rests = await client.from('restaurants').select('id').limit(1);
    if (rests.isEmpty) { print('No rests'); return; }
    final restId = rests.first['id'];

    // 3. Try insert
    final res = await client.from('reservations').insert({
      'user_id': userId,
      'restaurant_id': restId,
      'date': '2026-02-25',
      'time': '5:30 PM',
      'guests': 2,
      'special_requests': 'Test',
      'status': 'pending'
    }).select().single();
    
    print('Success: $res');
    
  } catch (e) {
    print('DATABASE ERROR: $e');
  }
}
