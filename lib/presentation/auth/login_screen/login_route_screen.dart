import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'login_screen.dart';

class LoginRouteScreen extends StatelessWidget {
  const LoginRouteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: Supabase.initialize(
        url: 'https://your-project-id.supabase.co',
        anonKey: 'your-anon-key',
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done) {
          return const LoginScreen();
        } else if (snapshot.hasError) {
          return Scaffold(
            body: Center(child: Text('Supabase init error: ${snapshot.error}')),
          );
        }
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      },
    );
  }
}