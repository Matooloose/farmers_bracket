import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/models.dart';

class OrderProvider extends ChangeNotifier {
  List<Order> _orders = [];
  bool _loading = false;
  String? _error;

  List<Order> get orders => _orders;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> fetchOrders(String userId) async {
    _loading = true;
    notifyListeners();
    try {
      final response = await Supabase.instance.client
          .from('orders')
          .select()
          .eq('user_id', userId);
      _orders = (response as List)
          .map((json) => Order.fromJson(json as Map<String, dynamic>))
          .toList();
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> createOrder(Order order) async {
    _loading = true;
    notifyListeners();
    try {
      await Supabase.instance.client.from('orders').insert(order.toJson());
      _orders.add(order);
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
}
