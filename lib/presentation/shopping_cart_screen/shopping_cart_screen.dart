import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sizer/sizer.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shimmer/shimmer.dart';
import './widgets/cart_item_card.dart';
import './widgets/empty_cart_widget.dart';
import '../../core/models.dart';

class ShoppingCartScreen extends StatefulWidget {
  const ShoppingCartScreen({super.key});

  @override
  State<ShoppingCartScreen> createState() => _ShoppingCartScreenState();
}

class _ShoppingCartScreenState extends State<ShoppingCartScreen> with TickerProviderStateMixin {
  List<CartItem> _cartItems = [];
  Map<String, Product> _products = {};
  double deliveryFee = 5.99;
  double taxRate = 0.08;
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
    _fetchCart();
  }

  @override
  void dispose() {
    _errorShakeController.dispose();
    super.dispose();
  }

  Future<void> _fetchCart() async {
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
      final cartRes = await supabase
          .from('cart')
          .select('*, product:products(*)')
          .eq('user_id', userId);
      final cartList = List<Map<String, dynamic>>.from(cartRes);
      final items = <CartItem>[];
      final products = <String, Product>{};
      for (final row in cartList) {
        final cartItem = CartItem.fromJson(row);
        final productJson = row['product'] as Map<String, dynamic>?;
        if (productJson != null) {
          products[cartItem.productId] = Product.fromJson(productJson);
        }
        items.add(cartItem);
      }
      setState(() {
        _cartItems = items;
        _products = products;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        errorMessage = 'Failed to load cart: $e';
        isLoading = false;
      });
      HapticFeedback.heavyImpact();
      _errorShakeController.forward(from: 0);
    }
  }

  double get subtotal {
    double sum = 0;
    for (final item in _cartItems) {
      final product = _products[item.productId];
      if (product != null) {
        sum += product.price * item.quantity;
      }
    }
    return sum;
  }

  double get tax => subtotal * taxRate;
  double get total => subtotal + deliveryFee + tax;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    Widget bodyWidget;
    if (isLoading) {
      bodyWidget = Center(
        child: Semantics(
          label: 'Loading shopping cart',
          child: Shimmer.fromColors(
            baseColor: Colors.grey[300]!,
            highlightColor: Colors.grey[100]!,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 80.w,
                  height: 16.h,
                  color: Colors.white,
                ),
                SizedBox(height: 4.h),
                ...List.generate(
                  3,
                  (i) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: Row(
                      children: [
                        Container(
                          width: 16.w,
                          height: 16.w,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        SizedBox(width: 4.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                height: 2.h,
                                width: 40.w,
                                color: Colors.white,
                              ),
                              SizedBox(height: 1.h),
                              Container(
                                height: 1.5.h,
                                width: 30.w,
                                color: Colors.white,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } else if (errorMessage != null) {
      bodyWidget = Center(
        child: AnimatedBuilder(
          animation: _errorShakeController,
          builder: (context, child) {
            final offset = _errorShakeAnimation.value;
            return Transform.translate(
              offset: Offset(offset, 0),
              child: Semantics(
                label: 'Error: ${errorMessage ?? ''}',
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(errorMessage!, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
                    SizedBox(height: 2.h),
                    ElevatedButton(
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        _fetchCart();
                      },
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    } else if (_cartItems.isEmpty) {
      bodyWidget = Semantics(
        label: 'Your cart is empty',
        child: EmptyCartWidget(
          onStartShopping: () {
            HapticFeedback.selectionClick();
            Navigator.pushNamed(context, '/product-listing-screen');
          },
        ),
      );
    } else {
      bodyWidget = SingleChildScrollView(
        child: Column(
          children: [
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.symmetric(vertical: 2.h),
              itemCount: _cartItems.length,
              itemBuilder: (context, index) {
                final cartItem = _cartItems[index];
                final product = _products[cartItem.productId];
                if (product == null) return const SizedBox.shrink();
                return Semantics(
                  label: 'Cart item: ${product.name}',
                  child: CartItemCard(
                    cartItem: cartItem,
                    product: product,
                    onQuantityChanged: (int newQty) {
                      HapticFeedback.selectionClick();
                      _onQuantityChanged(cartItem, newQty);
                    },
                    onRemove: () {
                      HapticFeedback.heavyImpact();
                      _removeItem(cartItem);
                    },
                  ),
                );
              },
            ),
            SizedBox(height: 2.h),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Shopping Cart'),
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        elevation: 2,
      ),
      body: bodyWidget,
      bottomNavigationBar: _cartItems.isNotEmpty && !isLoading && errorMessage == null
          ? _buildBottomBar(context, theme, colorScheme)
          : null,
    );
  }

  Widget _buildBottomBar(BuildContext context, ThemeData theme, ColorScheme colorScheme) {
    return Material(
      elevation: 8,
      color: colorScheme.surface,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(4.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Subtotal', style: theme.textTheme.bodyMedium),
                  Text('R${subtotal.toStringAsFixed(2)}',
                      style: theme.textTheme.bodyMedium),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Delivery Fee', style: theme.textTheme.bodyMedium),
                  Text('R${deliveryFee.toStringAsFixed(2)}',
                      style: theme.textTheme.bodyMedium),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Tax', style: theme.textTheme.bodyMedium),
                  Text('R${tax.toStringAsFixed(2)}',
                      style: theme.textTheme.bodyMedium),
                ],
              ),
              Divider(height: 2.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total',
                    style: theme.textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'R${total.toStringAsFixed(2)}',
                    style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.primary),
                  ),
                ],
              ),
              SizedBox(height: 2.h),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _cartItems.isEmpty
                      ? null
                      : () {
                          HapticFeedback.heavyImpact();
                          Navigator.pushNamed(context, '/checkout-screen');
                        },
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.symmetric(vertical: 2.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Proceed to Checkout',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              SizedBox(height: 1.h),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _onQuantityChanged(CartItem item, int newQty) async {
    try {
      final supabase = Supabase.instance.client;
      if (newQty <= 0) {
        await supabase.from('cart').delete().eq('id', item.id);
      } else {
        await supabase.from('cart').update({'quantity': newQty}).eq('id', item.id);
      }
      await _fetchCart();
    } catch (e) {
      setState(() {
        errorMessage = 'Failed to update cart: $e';
      });
      HapticFeedback.heavyImpact();
      _errorShakeController.forward(from: 0);
    }
  }

  Future<void> _removeItem(CartItem item) async {
    try {
      final supabase = Supabase.instance.client;
      await supabase.from('cart').delete().eq('id', item.id);
      await _fetchCart();
    } catch (e) {
      setState(() {
        errorMessage = 'Failed to remove item: $e';
      });
      HapticFeedback.heavyImpact();
      _errorShakeController.forward(from: 0);
    }
  }
}