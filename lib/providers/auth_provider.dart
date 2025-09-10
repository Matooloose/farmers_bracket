import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthProvider extends ChangeNotifier {
  Session? _session;
  bool _loading = true;
  String? _error;

  AuthProvider() {
    _session = Supabase.instance.client.auth.currentSession;
    Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      _session = data.session;
      _loading = false;
      notifyListeners();
    });
    _loading = false;
  }

  Session? get session => _session;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> signOut() async {
    _loading = true;
    notifyListeners();
    try {
      await Supabase.instance.client.auth.signOut();
      _session = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
}
