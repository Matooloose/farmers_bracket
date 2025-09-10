import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shimmer/shimmer.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}


class UserProfile {
  final String id;
  final String name;
  final String email;
  final String? avatarUrl;
  UserProfile({required this.id, required this.name, required this.email, this.avatarUrl});
  factory UserProfile.fromMap(Map<String, dynamic> map) => UserProfile(
    id: map['id'] ?? '',
    name: map['name'] ?? '',
    email: map['email'] ?? '',
    avatarUrl: map['avatar_url'],
  );
}


class Order {
  final String id;
  final DateTime createdAt;
  final double total;
  final String status;
  Order({required this.id, required this.createdAt, required this.total, required this.status});
  factory Order.fromMap(Map<String, dynamic> map) => Order(
    id: map['id'].toString(),
    createdAt: DateTime.tryParse(map['created_at'] ?? '') ?? DateTime.now(),
    total: (map['total'] as num?)?.toDouble() ?? 0.0,
    status: map['status'] ?? '',
  );
}

class _ProfileScreenState extends State<ProfileScreen> with TickerProviderStateMixin {
  bool notificationsOrderUpdates = true;
  bool notificationsPromotions = false;
  bool isDarkMode = false;

  UserProfile? user;
  List<Order> orderHistory = [];
  bool isLoading = true;
  String? errorMessage;
  late AnimationController _errorShakeController;
  late Animation<double> _errorShakeAnimation;

  @override
  void initState() {
    super.initState();
    _errorShakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _errorShakeAnimation = Tween<double>(begin: 0, end: 24)
        .chain(CurveTween(curve: Curves.elasticIn))
        .animate(_errorShakeController);
    _loadTheme();
    _fetchUserAndOrders();
  _errorShakeController.dispose();
  }

  Future<void> _fetchUserAndOrders() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });
    try {
      final supabase = Supabase.instance.client;
      final session = supabase.auth.currentSession;
      final userId = session?.user.id;
      if (userId == null) {
        setState(() {
          errorMessage = 'User not logged in.';
          isLoading = false;
        });
  HapticFeedback.heavyImpact();
  _errorShakeController.forward(from: 0);
        return;
      }
      // Fetch user profile
      final userRes = await supabase
          .from('users')
          .select()
          .eq('id', userId)
          .single();
      // Fetch order history
      final ordersRes = await supabase
          .from('orders')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);
      setState(() {
        user = UserProfile.fromMap(userRes);
        orderHistory = List<Map<String, dynamic>>.from(ordersRes).map((e) => Order.fromMap(e)).toList();
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        errorMessage = 'Failed to load profile: $e';
        isLoading = false;
      });
      HapticFeedback.heavyImpact();
      _errorShakeController.forward(from: 0);
    }
  }



  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      isDarkMode = prefs.getBool('isDarkMode') ?? false;
    });
  }

  Future<void> _toggleTheme(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkMode', value);
    setState(() {
      isDarkMode = value;
    });
    HapticFeedback.selectionClick();
    // Optionally, trigger theme change in your app here
  }

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await Supabase.instance.client.auth.signOut();
      if (context.mounted) {
        Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: isLoading
          ? Center(
              child: Semantics(
                label: 'Loading profile',
                child: Shimmer.fromColors(
                  baseColor: Colors.grey[300]!,
                  highlightColor: Colors.grey[100]!,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 120.w,
                          height: 120.w,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(60),
                          ),
                        ),
                        SizedBox(height: 24.h),
                        Container(
                          width: 180.w,
                          height: 24.h,
                          color: Colors.white,
                        ),
                        SizedBox(height: 16.h),
                        Container(
                          width: 120.w,
                          height: 20.h,
                          color: Colors.white,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )
          : errorMessage != null
              ? Center(
                  child: AnimatedBuilder(
                    animation: _errorShakeController,
                    builder: (context, child) {
                      final offset = _errorShakeAnimation.value;
                      return Transform.translate(
                        offset: Offset(offset * (_errorShakeController.status == AnimationStatus.forward ? 1 : 0), 0),
                        child: Semantics(
                          label: 'Error: ${errorMessage ?? ''}',
                          child: SingleChildScrollView(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(errorMessage!, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
                                SizedBox(height: 16.h),
                                ElevatedButton(
                                  onPressed: () {
                                    HapticFeedback.selectionClick();
                                    _fetchUserAndOrders();
                                  },
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: constraints.maxHeight),
                        child: IntrinsicHeight(
                          child: Column(
                            children: [
                              Expanded(
                                child: ListView(
                                  padding: EdgeInsets.all(16.w),
                                  shrinkWrap: true,
                                  physics: NeverScrollableScrollPhysics(),
                                  children: [
                                    // User Info Section
                                    if (user != null)
                                      Semantics(
                                        label: 'User profile for ${user!.name}',
                                        child: Row(
                                          children: [
                                            CircleAvatar(
                                              radius: 36,
                                              backgroundImage: user!.avatarUrl != null && user!.avatarUrl!.isNotEmpty
                                                  ? NetworkImage(user!.avatarUrl!)
                                                  : null,
                                              child: (user!.avatarUrl == null || user!.avatarUrl!.isEmpty)
                                                  ? const Icon(Icons.person, size: 36)
                                                  : null,
                                            ),
                                            SizedBox(width: 16.w),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(user!.name, style: Theme.of(context).textTheme.titleLarge),
                                                  SizedBox(height: 4.h),
                                                  Text(user!.email, style: Theme.of(context).textTheme.bodyMedium),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    SizedBox(height: 24.h),

                                    // Order History Section
                                    Text('Order History', style: Theme.of(context).textTheme.titleMedium),
                                    SizedBox(height: 8.h),
                                    if (orderHistory.isEmpty)
                                      Semantics(
                                        label: 'No orders yet',
                                        child: Column(
                                          children: [
                                            const Text('No orders yet.'),
                                            SizedBox(height: 8.h),
                                            ElevatedButton(
                                              onPressed: () {
                                                HapticFeedback.selectionClick();
                                                Navigator.of(context).pushNamed('/shop');
                                              },
                                              child: const Text('Shop Now'),
                                            ),
                                          ],
                                        ),
                                      )
                                    else
                                      ListView.separated(
                                        shrinkWrap: true,
                                        physics: const NeverScrollableScrollPhysics(),
                                        itemCount: orderHistory.length,
                                        separatorBuilder: (_, __) => const Divider(),
                                        itemBuilder: (context, i) {
                                          final order = orderHistory[i];
                                          return Semantics(
                                            label: 'Order ${order.id}, status ${order.status}',
                                            button: true,
                                            child: ListTile(
                                              title: Text('Order #${order.id}'),
                                              subtitle: Text(
                                                '${order.createdAt.toLocal().toString().split(' ')[0]} • \\${order.total.toStringAsFixed(2)}',
                                              ),
                                              trailing: Chip(
                                                label: Text(order.status),
                                                backgroundColor: order.status == 'Delivered'
                                                    ? Colors.green[100]
                                                    : Colors.orange[100],
                                              ),
                                              onTap: () {
                                                HapticFeedback.selectionClick();
                                                Navigator.of(context).pushNamed(
                                                  '/order_detail',
                                                  arguments: order.id,
                                                );
                                              },
                                            ),
                                          );
                                        },
                                      ),
                                    SizedBox(height: 24.h),

                                    // Settings Section
                                    Text('Settings', style: Theme.of(context).textTheme.titleMedium),
                                    SizedBox(height: 8.h),
                                    ListTile(
                                      leading: const Icon(Icons.location_on_outlined),
                                      title: const Text('Address Book'),
                                      trailing: const Icon(Icons.chevron_right),
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        Navigator.of(context).pushNamed('/address_book');
                                      },
                                    ),
                                    SwitchListTile(
                                      secondary: const Icon(Icons.notifications_active_outlined),
                                      title: const Text('Order Updates'),
                                      value: notificationsOrderUpdates,
                                      onChanged: (val) {
                                        HapticFeedback.selectionClick();
                                        setState(() => notificationsOrderUpdates = val);
                                      },
                                    ),
                                    SwitchListTile(
                                      secondary: const Icon(Icons.local_offer_outlined),
                                      title: const Text('Promotions'),
                                      value: notificationsPromotions,
                                      onChanged: (val) {
                                        HapticFeedback.selectionClick();
                                        setState(() => notificationsPromotions = val);
                                      },
                                    ),
                                    SwitchListTile(
                                      secondary: const Icon(Icons.brightness_6_outlined),
                                      title: const Text('Dark Mode'),
                                      value: isDarkMode,
                                      onChanged: _toggleTheme,
                                    ),
                                    SizedBox(height: 24.h),

                                    // Support Section
                                    Text('Support', style: Theme.of(context).textTheme.titleMedium),
                                    SizedBox(height: 8.h),
                                    ListTile(
                                      leading: const Icon(Icons.support_agent_outlined),
                                      title: const Text('Contact Support'),
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        Navigator.of(context).pushNamed('/support');
                                      },
                                    ),
                                    ListTile(
                                      leading: const Icon(Icons.help_outline),
                                      title: const Text('Help & FAQs'),
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        Navigator.of(context).pushNamed('/faq');
                                      },
                                    ),
                                    SizedBox(height: 32.h),

                                    // Logout Button
                                    Center(
                                      child: ElevatedButton.icon(
                                        icon: const Icon(Icons.logout),
                                        label: const Text('Logout'),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.red,
                                          foregroundColor: Colors.white,
                                          minimumSize: const Size(160, 48),
                                        ),
                                        onPressed: () {
                                          HapticFeedback.heavyImpact();
                                          _logout(context);
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}