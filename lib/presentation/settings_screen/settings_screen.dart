import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with TickerProviderStateMixin {
  bool _showLogoutSuccess = false;
  late AnimationController _successController;
  late Animation<double> _successFade;
  bool _notificationsEnabled = true;
  bool _darkMode = false;
  String _language = 'English';

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _successController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _successFade = CurvedAnimation(parent: _successController, curve: Curves.easeIn);
  _successController.dispose();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _notificationsEnabled = prefs.getBool('notificationsEnabled') ?? true;
      _darkMode = prefs.getBool('darkMode') ?? false;
      _language = prefs.getString('language') ?? 'English';
    });
  }

  Future<void> _updateNotifications(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notificationsEnabled', value);
    setState(() {
      _notificationsEnabled = value;
    });
    HapticFeedback.selectionClick();
  }

  Future<void> _updateDarkMode(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('darkMode', value);
    setState(() {
      _darkMode = value;
    });
    HapticFeedback.selectionClick();
    // Optionally, trigger theme change in your app here
  }

  Future<void> _updateLanguage(String? value) async {
    if (value == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language', value);
    setState(() {
      _language = value;
    });
    HapticFeedback.selectionClick();
    // Optionally, trigger locale change in your app here
  }

  Future<void> _logout(BuildContext context) async {
    // Clear user session, tokens, etc.
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    if (!mounted) return;
    setState(() {
      _showLogoutSuccess = true;
    });
    HapticFeedback.heavyImpact();
    _successController.forward(from: 0);
    await Future.delayed(const Duration(milliseconds: 900));
    setState(() {
      _showLogoutSuccess = false;
    });
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
  }

  void _showAboutDialog(BuildContext context) {
    HapticFeedback.selectionClick();
    showAboutDialog(
      context: context,
      applicationName: 'Farmers Bracket',
      applicationVersion: '1.0.0',
      applicationLegalese: '© 2024 Farmers Bracket',
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 16.0),
          child: Text('A platform to manage and connect farmers.'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
            children: [
              Semantics(
                label: 'Enable Notifications',
                toggled: _notificationsEnabled,
                child: SwitchListTile(
                  title: const Text('Enable Notifications'),
                  value: _notificationsEnabled,
                  onChanged: _updateNotifications,
                  secondary: const Icon(Icons.notifications),
                ),
              ),
              Semantics(
                label: 'Dark Mode',
                toggled: _darkMode,
                child: SwitchListTile(
                  title: const Text('Dark Mode'),
                  value: _darkMode,
                  onChanged: _updateDarkMode,
                  secondary: const Icon(Icons.dark_mode),
                ),
              ),
              Semantics(
                label: 'Language',
                child: ListTile(
                  leading: const Icon(Icons.language),
                  title: const Text('Language'),
                  trailing: DropdownButton<String>(
                    value: _language,
                    items: const [
                      DropdownMenuItem(value: 'English', child: Text('English')),
                      DropdownMenuItem(value: 'Swahili', child: Text('Swahili')),
                      DropdownMenuItem(value: 'French', child: Text('French')),
                    ],
                    onChanged: _updateLanguage,
                  ),
                ),
              ),
              const Divider(),
              Semantics(
                label: 'About',
                button: true,
                child: ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text('About'),
                  onTap: () => _showAboutDialog(context),
                ),
              ),
              Semantics(
                label: 'Logout',
                button: true,
                child: ListTile(
                  leading: const Icon(Icons.logout),
                  title: const Text('Logout'),
                  onTap: () => _logout(context),
                ),
              ),
            ],
          ),
          if (_showLogoutSuccess)
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: FadeTransition(
                opacity: _successFade,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Material(
                    color: Colors.green[50],
                    borderRadius: BorderRadius.circular(8),
                    child: ListTile(
                      leading: const Icon(Icons.check_circle, color: Colors.green),
                      title: const Text(
                        'Logout successful',
                        style: TextStyle(color: Colors.green, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}