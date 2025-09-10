import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'package:shimmer/shimmer.dart';
import 'package:flutter/services.dart';
import '../../core/app_export.dart';
import './widgets/checkout_progress_indicator.dart';
import '../../data/supabase_service.dart'; // You need to implement this service for Supabase calls
import '../../core/models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> with SingleTickerProviderStateMixin {
  int currentStep = 0;
  bool isProcessingPayment = false;
  bool acceptedTerms = false;

  // Step 1: Address
  Map<String, dynamic>? selectedAddress;
  List<Map<String, dynamic>> userAddresses = [];
  bool isAddingAddress = false;
  final _addressFormKey = GlobalKey<FormState>();
  String? newAddressLine, newCity, newZip;

  // Step 2: Delivery Time
  DateTime? selectedDate;
  String? selectedTimeSlot;
  final List<String> timeSlots = [
    "9am - 12pm",
    "12pm - 3pm",
    "3pm - 6pm",
    "6pm - 9pm"
  ];

  // Step 3: Review
  String specialInstructions = '';
  Map<String, dynamic>? selectedPaymentMethod;

  List<CartItem> cartItems = [];
  Map<String, Product> products = {}; // productId -> Product

  double get subtotal {
    return cartItems.fold(0.0, (sum, item) {
      final product = products[item.productId];
      if (product == null) return sum;
      return sum + (product.price * item.quantity);
    });
  }
  double get deliveryFee => 5.99;
  double get tax => subtotal * 0.08;
  double get total => subtotal + deliveryFee + tax;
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
    _fetchUserAddresses();
    _fetchCart();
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

  Future<void> _fetchCart() async {
    try {
      final supabase = Supabase.instance.client;
      final session = supabase.auth.currentSession;
      final userId = session?.user.id;
      if (userId == null) return;
      final cartRes = await supabase
          .from('cart')
          .select('*, product:products(*)')
          .eq('user_id', userId);
      final cartList = List<Map<String, dynamic>>.from(cartRes);
      final items = <CartItem>[];
      final prods = <String, Product>{};
      for (final row in cartList) {
        final cartItem = CartItem.fromJson(row);
        final productJson = row['product'] as Map<String, dynamic>?;
        if (productJson != null) {
          prods[cartItem.productId] = Product.fromJson(productJson);
        }
        items.add(cartItem);
      }
      setState(() {
        cartItems = items;
        products = prods;
      });
    } catch (e) {
      // Optionally handle error
    }
  }



  Future<void> _fetchUserAddresses() async {
    // Replace with your SupabaseService implementation
    final addresses = await SupabaseService().getUserAddresses();
    setState(() {
      userAddresses = addresses;
      if (userAddresses.isNotEmpty) {
        selectedAddress = userAddresses.first;
      }
    });
  }

  Future<void> _saveNewAddress() async {
    if (_addressFormKey.currentState?.validate() ?? false) {
      _addressFormKey.currentState?.save();
      final newAddress = {
        "address_line": newAddressLine,
        "city": newCity,
        "zip": newZip,
      };
      final saved = await SupabaseService().addUserAddress(newAddress);
      if (saved != null) {
        setState(() {
          userAddresses.add(saved);
          selectedAddress = saved;
          isAddingAddress = false;
        });
      }
    }
  }

  List<DateTime> get availableDates {
    final now = DateTime.now();
    return List.generate(3, (i) => now.add(Duration(days: i + 1)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: CustomIconWidget(
            iconName: 'arrow_back',
            color: colorScheme.onSurface,
            size: 6.w,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Checkout',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurface,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          CheckoutProgressIndicator(
            currentStep: currentStep,
            steps: const ['Address', 'Delivery', 'Review'],
          ),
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
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(4.w),
              child: AnimatedBuilder(
                animation: _shakeController,
                builder: (context, child) {
                  return Transform.translate(
                    offset: Offset(_shakeAnimation.value, 0),
                    child: child,
                  );
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (currentStep == 0) ...[
                      _buildAddressSection(theme, colorScheme),
                    ],
                    if (currentStep == 1) ...[
                      _buildDeliveryTimeSection(theme, colorScheme),
                    ],
                    if (currentStep == 2) ...[
                      _buildOrderReviewSection(theme, colorScheme),
                    ],
                    SizedBox(height: 10.h),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomActionBar(context, theme, colorScheme),
    );
  }

  Widget _buildAddressSection(ThemeData theme, ColorScheme colorScheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Select Delivery Address',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
        ...userAddresses.map((address) => RadioListTile<Map<String, dynamic>>(
              value: address,
              groupValue: selectedAddress,
              onChanged: (val) => setState(() => selectedAddress = val),
              title: Text(
                  "${address['address_line']}, ${address['city']} ${address['zip']}"),
            )),
        if (isAddingAddress)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 2.h),
            child: Form(
              key: _addressFormKey,
              child: Column(
                children: [
                  TextFormField(
                    decoration: const InputDecoration(labelText: 'Address Line'),
                    onSaved: (v) => newAddressLine = v,
                    validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                  ),
                  TextFormField(
                    decoration: const InputDecoration(labelText: 'City'),
                    onSaved: (v) => newCity = v,
                    validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                  ),
                  TextFormField(
                    decoration: const InputDecoration(labelText: 'ZIP Code'),
                    onSaved: (v) => newZip = v,
                    validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                  ),
                  SizedBox(height: 2.h),
                  Row(
                    children: [
                      ElevatedButton(
                        onPressed: _saveNewAddress,
                        child: const Text('Save Address'),
                      ),
                      SizedBox(width: 2.w),
                      TextButton(
                        onPressed: () => setState(() => isAddingAddress = false),
                        child: const Text('Cancel'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          )
        else
          TextButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Add New Address'),
            onPressed: () => setState(() => isAddingAddress = true),
          ),
      ],
    );
  }

  Widget _buildDeliveryTimeSection(ThemeData theme, ColorScheme colorScheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Select Delivery Date',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
        SizedBox(height: 1.h),
        Wrap(
          spacing: 2.w,
          children: availableDates
              .map((date) => ChoiceChip(
                    label: Text("${date.day}/${date.month}/${date.year}"),
                    selected: selectedDate == date,
                    onSelected: (_) => setState(() => selectedDate = date),
                  ))
              .toList(),
        ),
        SizedBox(height: 2.h),
        Text('Select Time Slot',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
        SizedBox(height: 1.h),
        Wrap(
          spacing: 2.w,
          children: timeSlots
              .map((slot) => ChoiceChip(
                    label: Text(slot),
                    selected: selectedTimeSlot == slot,
                    onSelected: (_) => setState(() => selectedTimeSlot = slot),
                  ))
              .toList(),
        ),
      ],
    );
  }

  Widget _buildOrderReviewSection(ThemeData theme, ColorScheme colorScheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Order Summary',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
        ...cartItems.map((item) {
          final product = products[item.productId];
          if (product == null) return const SizedBox.shrink();
          return ListTile(
            leading: product.imageUrl != null
                ? Image.network(product.imageUrl!, width: 10.w, height: 10.w, fit: BoxFit.cover)
                : null,
            title: Text(product.name),
            subtitle: Text('${item.quantity} ${product.unit ?? ''}'),
            trailing: Text('R${(product.price * item.quantity).toStringAsFixed(2)}'),
          );
        }),
        Divider(),
        ListTile(
          title: const Text('Subtotal'),
          trailing: Text('\$${subtotal.toStringAsFixed(2)}'),
        ),
        ListTile(
          title: const Text('Delivery Fee'),
          trailing: Text('\$${deliveryFee.toStringAsFixed(2)}'),
        ),
        ListTile(
          title: const Text('Tax'),
          trailing: Text('\$${tax.toStringAsFixed(2)}'),
        ),
        ListTile(
          title: Text('Total', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          trailing: Text('\$${total.toStringAsFixed(2)}', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        ),
        SizedBox(height: 2.h),
        ListTile(
          title: const Text('Deliver to'),
          subtitle: Text(selectedAddress != null
              ? "${selectedAddress!['address_line']}, ${selectedAddress!['city']} ${selectedAddress!['zip']}"
              : 'No address selected'),
        ),
        ListTile(
          title: const Text('Delivery Time'),
          subtitle: Text(selectedDate != null && selectedTimeSlot != null
              ? "${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year} $selectedTimeSlot"
              : 'No time selected'),
        ),
        SizedBox(height: 2.h),
        Row(
          children: [
            Checkbox(
              value: acceptedTerms,
              onChanged: (v) => setState(() => acceptedTerms = v ?? false),
            ),
            Expanded(
              child: Text(
                  'I agree to the Terms of Service and Privacy Policy.'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBottomActionBar(
      BuildContext context, ThemeData theme, ColorScheme colorScheme) {
    return Container(
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withOpacity(0.05),
            offset: const Offset(0, -2),
            blurRadius: 8,
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            if (currentStep > 0)
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() => currentStep--);
                  },
                  child: const Text('Back'),
                ),
              ),
            if (currentStep > 0) SizedBox(width: 4.w),
            Expanded(
              flex: currentStep == 0 ? 1 : 2,
              child: ElevatedButton(
                onPressed: _canProceed()
                    ? () async {
                        if (currentStep < 2) {
                          HapticFeedback.lightImpact();
                          setState(() => currentStep++);
                        } else {
                          await _placeOrder();
                        }
                      }
                    : () {
                        _triggerError('Please complete all required fields.');
                      },
                child: isProcessingPayment
                    ? Shimmer.fromColors(
                        baseColor: Colors.grey[300]!,
                        highlightColor: Colors.grey[100]!,
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      )
                    : Text(currentStep < 2 ? 'Continue' : 'Place Order'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _canProceed() {
    if (currentStep == 0) {
      return selectedAddress != null;
    } else if (currentStep == 1) {
      return selectedDate != null && selectedTimeSlot != null;
    } else if (currentStep == 2) {
      return acceptedTerms && !isProcessingPayment;
    }
    return false;
  }

  Future<void> _placeOrder() async {
    setState(() => isProcessingPayment = true);
    try {
      final orderData = {
        "address": selectedAddress,
        "delivery_date": selectedDate?.toIso8601String(),
        "delivery_time": selectedTimeSlot,
        "cart_items": cartItems,
        "subtotal": subtotal,
        "delivery_fee": deliveryFee,
        "tax": tax,
        "total": total,
        "special_instructions": specialInstructions,
      };
      await SupabaseService().placeOrder(orderData);
      if (mounted) {
        _triggerSuccess('Order placed successfully!');
        // Optionally clear cart here if you have a cart provider
        await Future.delayed(const Duration(milliseconds: 800));
        Navigator.pushReplacementNamed(context, '/order-confirmation');
      }
    } catch (e) {
      if (mounted) {
        _triggerError('Order failed: $e');
      }
    } finally {
      if (mounted) setState(() => isProcessingPayment = false);
    }
  }
}