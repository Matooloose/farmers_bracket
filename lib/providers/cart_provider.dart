import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/models.dart';

class CartProvider extends ChangeNotifier {
  List<CartItem> _items = [];
  bool _loading = false;
  String? _error;

  List<CartItem> get items => _items;
  int get cartCount => _items.length;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> fetchCart(String userId) async {
    _loading = true;
    notifyListeners();
    try {
      final response = await Supabase.instance.client
          .from('cart')
          .select()
          .eq('user_id', userId);
      _items = (response as List)
          .map((json) => CartItem.fromJson(json as Map<String, dynamic>))
          .toList();
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> addToCart(CartItem item) async {
    _loading = true;
    notifyListeners();
    try {
      await Supabase.instance.client.from('cart').insert(item.toJson());
      _items.add(item);
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> removeFromCart(String id) async {
    _loading = true;
    notifyListeners();
    try {
      await Supabase.instance.client.from('cart').delete().eq('id', id);
      _items.removeWhere((item) => item.id == id);
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
}
