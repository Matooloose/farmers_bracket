import 'package:farmers_bracket/presentation/customer_home_screen/customer_home_screen.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'login_screen/login_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  Session? _session;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _session = Supabase.instance.client.auth.currentSession;
    // Listen for auth state changes
    Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      if (_session?.accessToken != data.session?.accessToken) {
        setState(() {
          _session = data.session;
          _loading = false;
        });
      } else if (_loading) {
        setState(() {
          _loading = false;
        });
      }
    });
    // If no auth event fires, still clear loading after first build
    if (_loading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _loading) {
          setState(() {
            _loading = false;
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_session != null) {
      return const CustomerHomeScreen();
    } else {
      return const LoginScreen();
    }
  }
}
