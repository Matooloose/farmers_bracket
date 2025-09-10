import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'package:shimmer/shimmer.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';

import '../../core/app_export.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import '../../widgets/custom_bottom_bar.dart';
import '../../widgets/custom_icon_widget.dart';
import './widgets/category_chips_widget.dart';
import './widgets/featured_farms_widget.dart';
import './widgets/popular_products_widget.dart';
import '../../providers/cart_provider.dart';


class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({super.key});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> with SingleTickerProviderStateMixin {
  final GlobalKey<RefreshIndicatorState> _refreshIndicatorKey =
      GlobalKey<RefreshIndicatorState>();
  bool _isLoading = false;
  String _selectedCategory = "All";
  String _location = "Detecting location...";

  bool _useManualLocation = false;
  String _manualLocation = "";

  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;
  String? _errorMessage;
  String? _successMessage;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _shakeAnimation = Tween<double>(begin: 0, end: 16).chain(CurveTween(curve: Curves.elasticIn)).animate(_shakeController);
    _loadInitialData();
    _detectLocation();
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  void _triggerError(String message) {
    setState(() {
      _errorMessage = message;
      _successMessage = null;
    });
    _shakeController.forward(from: 0);
    HapticFeedback.heavyImpact();
  }

  void _triggerSuccess(String message) {
    setState(() {
      _successMessage = message;
      _errorMessage = null;
    });
    HapticFeedback.lightImpact();
  }

  Future<void> _detectLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() {
        _location = "Location services are disabled";
      });
      _triggerError("Location services are disabled");
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        setState(() {
          _location = "Location permission denied";
        });
        _triggerError("Location permission denied");
        return;
      }
    }
    if (permission == LocationPermission.deniedForever) {
      setState(() {
        _location = "Location permission permanently denied";
      });
      _triggerError("Location permission permanently denied");
      return;
    }

    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      List<Placemark> placemarks = await placemarkFromCoordinates(pos.latitude, pos.longitude);
      String place = "Unknown location";
      if (placemarks.isNotEmpty) {
        final p = placemarks.first;
        place = [p.locality, p.subAdministrativeArea, p.administrativeArea, p.country]
            .where((e) => e != null && e.isNotEmpty)
            .join(", ");
      }
      setState(() {
        _location = place;
      });
      _triggerSuccess("Location updated");
    } catch (e) {
      setState(() {
        _location = "Failed to get location";
      });
      _triggerError("Failed to get location");
    }
  }

  Future<void> _loadInitialData() async {
    setState(() {
      _isLoading = true;
    });
    await Future.delayed(const Duration(milliseconds: 1500));
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _handleRefresh() async {
    await Future.delayed(const Duration(milliseconds: 1000));
    if (mounted) {
      setState(() {});
    }
  }

  void _onCategorySelected(String category) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedCategory = category;
    });
    Navigator.pushNamed(
      context,
      '/product-listing-screen',
      arguments: {'category': category},
    );
  }

  void _onSearchSubmitted(String query) {
    HapticFeedback.selectionClick();
    Navigator.pushNamed(
      context,
      '/product-listing-screen',
      arguments: {'search': query},
    );
  }

  void _onFarmTapped(String farmId) {
    HapticFeedback.selectionClick();
    Navigator.pushNamed(
      context,
      '/farm-profile-screen',
      arguments: {'farmId': farmId},
    );
  }

  void _onProductTapped(String productId) {
    HapticFeedback.selectionClick();
    Navigator.pushNamed(
      context,
      '/product-detail-screen',
      arguments: {'productId': productId},
    );
  }

  void _onChangeLocation() async {
    HapticFeedback.selectionClick();
    showDialog(
      context: context,
      builder: (context) {
        TextEditingController controller = TextEditingController(text: _manualLocation);
        bool tempManual = _useManualLocation;
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text('Set Location'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Text('Manual entry'),
                      Switch(
                        value: tempManual,
                        onChanged: (val) async {
                          setStateDialog(() {
                            tempManual = val;
                          });
                          if (!val) {
                            setState(() {
                              _useManualLocation = false;
                            });
                            await _detectLocation();
                            if (Navigator.canPop(context)) {
                              Navigator.pop(context);
                            }
                          }
                        },
                      ),
                    ],
                  ),
                  if (tempManual)
                    TextField(
                      controller: controller,
                      decoration: const InputDecoration(
                        labelText: 'Enter location',
                      ),
                      onSubmitted: (val) async {
                        setState(() {
                          _useManualLocation = true;
                          _manualLocation = val;
                          _location = _manualLocation.isNotEmpty ? _manualLocation : "Location not set";
                        });
                        _triggerSuccess("Manual location set");
                        if (Navigator.canPop(context)) {
                          Navigator.pop(context);
                        }
                      },
                    ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () async {
                    if (tempManual) {
                      setState(() {
                        _useManualLocation = true;
                        _manualLocation = controller.text;
                        _location = _manualLocation.isNotEmpty ? _manualLocation : "Location not set";
                      });
                      _triggerSuccess("Manual location set");
                    } else {
                      setState(() {
                        _useManualLocation = false;
                      });
                      await _detectLocation();
                    }
                    Navigator.pop(context);
                  },
                  child: const Text('OK'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return "Good Morning!";
    if (hour < 18) return "Good Afternoon!";
    return "Good Evening!";
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Scaffold(
      backgroundColor: colorScheme.surface,
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: BoxDecoration(
                color: colorScheme.primary,
              ),
              child: Text(
                'Farmers Bracket',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: colorScheme.onPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.home),
              title: const Text('Home'),
              onTap: () {
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.shopping_cart),
              title: const Text('Cart'),
              onTap: () {
                Navigator.pushNamed(context, '/shopping-cart-screen');
              },
            ),
            ListTile(
              leading: const Icon(Icons.message),
              title: const Text('Messages'),
              onTap: () {
                Navigator.pushNamed(context, '/messages-screen');
              },
            ),
            ListTile(
              leading: const Icon(Icons.settings),
              title: const Text('Settings'),
              onTap: () {
                Navigator.pushNamed(context, '/settings');
              },
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? _buildLoadingState(theme, colorScheme)
            : SingleChildScrollView(
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      if (_errorMessage != null || _successMessage != null)
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 350),
                          transitionBuilder: (child, anim) => FadeTransition(opacity: anim, child: child),
                          child: Padding(
                            key: ValueKey(_errorMessage ?? _successMessage),
                            padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
                            child: Material(
                              color: _errorMessage != null ? Colors.red[50] : Colors.green[50],
                              borderRadius: BorderRadius.circular(8),
                              child: ListTile(
                                leading: Icon(_errorMessage != null ? Icons.error_outline : Icons.check_circle_outline,
                                    color: _errorMessage != null ? Colors.red : Colors.green),
                                title: Text(
                                  _errorMessage ?? _successMessage ?? '',
                                  style: TextStyle(
                                    color: _errorMessage != null ? Colors.red : Colors.green,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  semanticsLabel: _errorMessage != null ? 'Error: ${_errorMessage!}' : 'Success: ${_successMessage!}',
                                ),
                              ),
                            ),
                          ),
                        ),
                      SizedBox(height: 8),
                      // The main content should still expand to fill available space
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.8,
                        child: AnimatedBuilder(
                          animation: _shakeController,
                          builder: (context, child) {
                            return Transform.translate(
                              offset: Offset(_shakeAnimation.value, 0),
                              child: child,
                            );
                          },
                          child: _buildMainContent(theme, colorScheme),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
      bottomNavigationBar: Consumer<CartProvider>(
        builder: (context, cartProvider, _) => CustomBottomBar(
          currentIndex: 0,
          variant: CustomBottomBarVariant.standard,
          cartCount: cartProvider.items.length,
        ),
      ),
    );
  }

  Widget _buildLoadingState(ThemeData theme, ColorScheme colorScheme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 120,
            height: 120,
            child: Shimmer.fromColors(
              baseColor: Colors.grey[300]!,
              highlightColor: Colors.grey[100]!,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(60),
                ),
              ),
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            "Loading fresh products...",
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainContent(ThemeData theme, ColorScheme colorScheme) {
    return RefreshIndicator(
      key: _refreshIndicatorKey,
      onRefresh: _handleRefresh,
      color: colorScheme.primary,
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // App Bar
          SliverAppBar(
            floating: true,
            snap: true,
            backgroundColor: colorScheme.surface,
            elevation: 0,
            surfaceTintColor: Colors.transparent,
            leading: Builder(
              builder: (context) => IconButton(
                icon: CustomIconWidget(
                  iconName: 'menu',
                  color: colorScheme.onSurface,
                  size: 24,
                ),
                onPressed: () {
                  Scaffold.of(context).openDrawer();
                },
              ),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _getGreeting(),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        _location,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: CustomIconWidget(
                        iconName: 'location_on',
                        color: colorScheme.primary,
                        size: 20,
                      ),
                      onPressed: _onChangeLocation,
                      tooltip: "Change location",
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: Stack(
                  children: [
                    CustomIconWidget(
                      iconName: 'notifications_outlined',
                      color: colorScheme.onSurface,
                      size: 24,
                    ),
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: colorScheme.error,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 12,
                          minHeight: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                onPressed: () {
                  Navigator.pushNamed(context, '/notifications-screen');
                },
              ),
              SizedBox(width: 2.w),
            ],
          ),

          // Search Bar
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.5.h),
              child: /* Replace this with your actual SearchBarWidget import */
                  // SearchBarWidget(
                  //   onTap: () {
                  //     FocusScope.of(context).requestFocus(FocusNode());
                  //     Navigator.pushNamed(context, '/product-listing-screen');
                  //   },
                  //   onSubmitted: _onSearchSubmitted,
                  // ),
                  TextField(
                onSubmitted: _onSearchSubmitted,
                readOnly: true,
                onTap: () {
                  FocusScope.of(context).requestFocus(FocusNode());
                  Navigator.pushNamed(context, '/product-listing-screen');
                },
                decoration: InputDecoration(
                  hintText: "Search for products...",
                  prefixIcon: Icon(Icons.search, color: colorScheme.primary),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  contentPadding: EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                ),
              ),
            ),
          ),

          // Category Chips
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(left: 4.w, right: 4.w, bottom: 1.5.h),
              child: CategoryChipsWidget(
                selectedCategory: _selectedCategory,
                onCategorySelected: _onCategorySelected,
              ),
            ),
          ),

          // Featured Farms Section
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 2.h),
              child: FeaturedFarmsWidget(
                onFarmTapped: _onFarmTapped,
              ),
            ),
          ),

          // Popular Products Section
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 2.h),
              child: PopularProductsWidget(
                onProductTapped: _onProductTapped,
                category: _selectedCategory,
              ),
            ),
          ),

          // Empty state for no products
          if (_selectedCategory != "All" && _shouldShowEmptyState())
            SliverToBoxAdapter(
              child: _buildEmptyState(theme, colorScheme),
            ),
        ],
      ),
    );
  }

  bool _shouldShowEmptyState() {
    // Logic to determine if empty state should be shown
    return false; // For demo purposes, always show content
  }

  Widget _buildEmptyState(ThemeData theme, ColorScheme colorScheme) {
    return AnimatedBuilder(
      animation: _shakeController,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(_shakeAnimation.value, 0),
          child: child,
        );
      },
      child: Container(
        padding: EdgeInsets.all(8.w),
        child: Column(
          children: [
            CustomIconWidget(
              iconName: 'search_off',
              color: colorScheme.onSurfaceVariant,
              size: 64,
            ),
            SizedBox(height: 2.h),
            Text(
              "No products found in your area",
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 1.h),
            Text(
              "Try expanding your search radius to discover more fresh products from nearby farms.",
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 3.h),
            ElevatedButton.icon(
              onPressed: () {
                HapticFeedback.selectionClick();
                _triggerError('No products found. Try expanding your search.');
              },
              icon: CustomIconWidget(
                iconName: 'tune',
                color: colorScheme.onPrimary,
                size: 18,
              ),
              label: const Text("Expand Search Radius"),
            ),
          ],
        ),
      ),
    );
  }
}