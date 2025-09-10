import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  final _client = Supabase.instance.client;

  // Fetch user addresses from Supabase
  Future<List<Map<String, dynamic>>> getUserAddresses() async {
    final user = _client.auth.currentUser;
    if (user == null) return [];
    final data = await _client
        .from('addresses')
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false);
    return (data as List<dynamic>).cast<Map<String, dynamic>>();
  }

  // Add a new address for the user
  Future<Map<String, dynamic>?> addUserAddress(Map<String, dynamic> address) async {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    final newAddress = {
      ...address,
      'user_id': user.id,
      'created_at': DateTime.now().toIso8601String(),
    };
    final data = await _client.from('addresses').insert(newAddress).select().maybeSingle();
    return data;
  }

  // Place an order
  Future<void> placeOrder(Map<String, dynamic> orderData) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('User not logged in');
    final order = {
      ...orderData,
      'user_id': user.id,
      'created_at': DateTime.now().toIso8601String(),
    };
    await _client.from('orders').insert(order);
  }
}
