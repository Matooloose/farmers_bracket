import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shimmer/shimmer.dart';
import 'package:flutter/services.dart';
import '../../core/models.dart';


class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({Key? key}) : super(key: key);

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

// Use Order and CartItem/Product from core/models.dart

// Remove OrderDetail, use Order from core/models.dart

class _OrderDetailScreenState extends State<OrderDetailScreen> with SingleTickerProviderStateMixin {
  Order? order;
  List<CartItem> orderItems = [];
  Map<String, Product> products = {};
  bool isLoading = true;
  String? errorMessage;
  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _shakeAnimation = Tween<double>(begin: 0, end: 16).chain(CurveTween(curve: Curves.elasticIn)).animate(_shakeController);
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    final orderId = args is String ? args : (args is Map && args['orderId'] != null ? args['orderId'] : null);
    if (orderId != null) {
      _fetchOrder(orderId);
    } else {
      setState(() {
        errorMessage = 'Order ID not found.';
        isLoading = false;
      });
    }
  }

  Future<void> _fetchOrder(String orderId) async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });
    try {
      final supabase = Supabase.instance.client;
      final orderRes = await supabase.from('orders').select().eq('id', orderId).single();
      final itemsRes = await supabase.from('order_items').select('*, product:products(*)').eq('order_id', orderId);
      final itemsList = List<Map<String, dynamic>>.from(itemsRes);
      final items = <CartItem>[];
      final prods = <String, Product>{};
      for (final row in itemsList) {
        final cartItem = CartItem.fromJson(row);
        final productJson = row['product'] as Map<String, dynamic>?;
        if (productJson != null) {
          prods[cartItem.productId] = Product.fromJson(productJson);
        }
        items.add(cartItem);
      }
      setState(() {
        order = Order.fromJson(orderRes);
        orderItems = items;
        products = prods;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        errorMessage = 'Failed to load order: $e';
        isLoading = false;
      });
      _shakeController.forward(from: 0);
      HapticFeedback.heavyImpact();
    }
  }

  void _onReportIssue(BuildContext context) {
    if (order == null) return;
    HapticFeedback.selectionClick();
    Navigator.pushNamed(
      context,
      '/messages_screen',
      arguments: {
        'orderId': order!.id,
        'initialMessage': 'Hi, I need help with my order ${order!.id}.',
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Order Details')),
      body: isLoading
          ? Center(
              child: Shimmer.fromColors(
                baseColor: Colors.grey[300]!,
                highlightColor: Colors.grey[100]!,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 200,
                      height: 32,
                      color: Colors.white,
                    ),
                    const SizedBox(height: 24),
                    ...List.generate(3, (i) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                      child: Row(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  height: 16,
                                  width: 120,
                                  color: Colors.white,
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  height: 14,
                                  width: 80,
                                  color: Colors.white,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )),
                  ],
                ),
              ),
            )
          : errorMessage != null
              ? Center(
                  child: AnimatedBuilder(
                    animation: _shakeController,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(_shakeAnimation.value, 0),
                        child: child,
                      );
                    },
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 350),
                      transitionBuilder: (child, anim) => FadeTransition(opacity: anim, child: child),
                      child: Column(
                        key: ValueKey(errorMessage),
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Material(
                            color: Colors.red[50],
                            borderRadius: BorderRadius.circular(8),
                            child: ListTile(
                              leading: const Icon(Icons.error_outline, color: Colors.red),
                              title: Text(
                                errorMessage!,
                                style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
                                semanticsLabel: 'Error: ',
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              _fetchOrder(order?.id ?? '');
                            },
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : order == null
                  ? const Center(child: Text('Order not found.'))
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Timeline
                          Text('Order Status', style: Theme.of(context).textTheme.titleMedium),
                          Stepper(
                            physics: const NeverScrollableScrollPhysics(),
                            currentStep: order!.currentStep ?? 0,
                            controlsBuilder: (context, details) => const SizedBox.shrink(),
              steps: (order!.steps ?? [])
                .asMap()
                .entries
                .map((entry) => Step(
                    title: Text(entry.value),
                    content: const SizedBox.shrink(),
                    isActive: entry.key <= (order!.currentStep ?? 0),
                    state: entry.key < (order!.currentStep ?? 0)
                      ? StepState.complete
                      : entry.key == (order!.currentStep ?? 0)
                        ? StepState.editing
                        : StepState.indexed,
                  ))
                .toList(),
                          ),
                          const SizedBox(height: 16),

                          // Order Summary
                          Text('Order Summary', style: Theme.of(context).textTheme.titleMedium),
                          ...orderItems.map((item) {
                            final product = products[item.productId];
                            if (product == null) return const SizedBox.shrink();
                            return ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text('${product.name} x${item.quantity}'),
                              trailing: Text('R${(product.price * item.quantity).toStringAsFixed(2)}'),
                            );
                          }),
                          const Divider(),

                          // Delivery Info
                          Text('Delivery Info', style: Theme.of(context).textTheme.titleMedium),
                          ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.location_on_outlined),
                            title: Text(order!.deliveryAddress ?? ''),
                            subtitle: Text('Time: ${order!.deliveryWindow}'),
                          ),
                          const Divider(),

                          // Cost Breakdown
                          Text('Cost Breakdown', style: Theme.of(context).textTheme.titleMedium),
                          _buildCostRow('Subtotal', order!.subtotal ?? 0),
                          _buildCostRow('Tax', order!.tax ?? 0),
                          _buildCostRow('Delivery Fee', order!.deliveryFee ?? 0),
                          const SizedBox(height: 4),
                          _buildCostRow('Total', order!.total, isTotal: true),
                          const SizedBox(height: 24),

                          // Action Button
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              icon: const Icon(Icons.support_agent_outlined),
                              label: const Text('Report an Issue / Get Help'),
                              onPressed: () => _onReportIssue(context),
                            ),
                          ),
                        ],
                      ),
                    ),
    );
  }

  Widget _buildCostRow(String label, double value, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: isTotal ? const TextStyle(fontWeight: FontWeight.bold) : null),
          Text('\$${value.toStringAsFixed(2)}', style: isTotal ? const TextStyle(fontWeight: FontWeight.bold) : null),
        ],
      ),
    );
  }
}