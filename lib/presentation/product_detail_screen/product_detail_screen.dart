import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import 'package:shimmer/shimmer.dart';
import '../../core/app_export.dart';
import '../../providers/product_provider.dart';
import '../../providers/cart_provider.dart';
import '../../core/models.dart';
import './widgets/availability_section.dart';
import './widgets/product_description_section.dart';
import './widgets/product_image_gallery.dart';
import './widgets/product_pricing_section.dart';
// import './widgets/related_products_section.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> with TickerProviderStateMixin {
  late AnimationController _errorShakeController;
  late Animation<double> _errorShakeAnimation;
  int _selectedQuantity = 1;
  late final SupabaseClient supabase;
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _reviewsKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    supabase = Supabase.instance.client;
    _errorShakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _errorShakeAnimation = Tween<double>(begin: 0, end: 24)
        .chain(CurveTween(curve: Curves.elasticIn))
        .animate(_errorShakeController);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _errorShakeController.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _fetchProductExtras(String productId) async {
    final reviewsRes = await supabase
        .from('reviews')
        .select()
        .eq('product_id', productId)
        .order('created_at', ascending: false);

    final ratingRes = await supabase
        .from('reviews')
        .select('rating')
        .eq('product_id', productId);

    double averageRating = 0.0;
    int totalReviews = 0;
    if (ratingRes.isNotEmpty) {
      totalReviews = ratingRes.length;
      averageRating = ratingRes
              .map((r) => (r['rating'] as num?)?.toDouble() ?? 0.0)
              .fold<double>(0.0, (a, b) => a + b) /
          totalReviews;
    }

    final availabilityRes = await supabase
        .from('product_availability')
        .select()
        .eq('product_id', productId)
        .maybeSingle();

    return {
      'reviews': reviewsRes,
      'averageRating': averageRating,
      'totalReviews': totalReviews,
      'availability': availabilityRes,
    };
  }

  void _handleQuantityChanged(int newQuantity) {
    setState(() {
      _selectedQuantity = newQuantity;
    });
  }

  Future<void> _addToCart(Product product) async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      if (!mounted) return;
      HapticFeedback.heavyImpact();
      _errorShakeController.forward(from: 0);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to continue.')),
      );
      return;
    }
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    final cartItem = CartItem(
      id: UniqueKey().toString(),
      productId: product.id,
      quantity: _selectedQuantity,
      userId: user.id,
    );
    await cartProvider.addToCart(cartItem);
    HapticFeedback.mediumImpact();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Added to cart')),
    );
  }

  void _goToFarmProfile() {
    // Implement navigation to farm profile
  }

  @override
  Widget build(BuildContext context) {
    final productId = ModalRoute.of(context)?.settings.arguments as String?;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Consumer<ProductProvider>(
      builder: (context, provider, _) {
        if (provider.loading) {
          return Scaffold(
            body: Center(
              child: Semantics(
                label: 'Loading product details',
                child: Shimmer.fromColors(
                  baseColor: Colors.grey[300]!,
                  highlightColor: Colors.grey[100]!,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 200,
                        height: 200,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Container(
                        width: 120,
                        height: 24,
                        color: Colors.white,
                      ),
                      const SizedBox(height: 16),
                      Container(
                        width: 80,
                        height: 20,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }
        if (provider.error != null) {
          HapticFeedback.heavyImpact();
          _errorShakeController.forward(from: 0);
          return Scaffold(
            body: Center(
              child: AnimatedBuilder(
                animation: _errorShakeController,
                builder: (context, child) {
                  final offset = _errorShakeAnimation.value;
                  return Transform.translate(
                    offset: Offset(offset * (_errorShakeController.status == AnimationStatus.forward ? 1 : 0), 0),
                    child: Semantics(
                      label: 'Error: Failed to load product',
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('Failed to load product', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 8),
                          ElevatedButton(
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              provider.fetchProducts();
                            },
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        }
        final product = provider.products.firstWhere(
          (p) => p.id == productId,
          orElse: () => Product(
            id: '',
            name: 'Product not found',
            price: 0.0,
          ),
        );
        if (product.id.isEmpty) {
          HapticFeedback.heavyImpact();
          _errorShakeController.forward(from: 0);
          return const Scaffold(
            body: Center(child: Text('Product not found')),
          );
        }

        return FutureBuilder<Map<String, dynamic>>(
          future: _fetchProductExtras(product.id),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Scaffold(
                body: Center(
                  child: Semantics(
                    label: 'Loading product details',
                    child: Shimmer.fromColors(
                      baseColor: Colors.grey[300]!,
                      highlightColor: Colors.grey[100]!,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 200,
                            height: 200,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Container(
                            width: 120,
                            height: 24,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 16),
                          Container(
                            width: 80,
                            height: 20,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }
            if (snapshot.hasError) {
              HapticFeedback.heavyImpact();
              _errorShakeController.forward(from: 0);
              return Scaffold(
                body: Center(
                  child: AnimatedBuilder(
                    animation: _errorShakeController,
                    builder: (context, child) {
                      final offset = _errorShakeAnimation.value;
                      return Transform.translate(
                        offset: Offset(offset * (_errorShakeController.status == AnimationStatus.forward ? 1 : 0), 0),
                        child: Semantics(
                          label: 'Error: Failed to load product details',
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('Failed to load product details', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
                              const SizedBox(height: 8),
                              ElevatedButton(
                                onPressed: () {
                                  HapticFeedback.selectionClick();
                                  provider.fetchProducts();
                                },
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              );
            }
            final extras = snapshot.data ?? {};
            final List<Review> reviews = (extras['reviews'] as List<dynamic>? ?? [])
                .map((json) => Review.fromJson(json as Map<String, dynamic>))
                .toList();
            final double averageRating = extras['averageRating']?.toDouble() ?? 0.0;
            final int totalReviews = extras['totalReviews'] ?? 0;
            final Map<String, dynamic>? availability = extras['availability'] as Map<String, dynamic>?;
            final bool isOutOfStock = (availability?['stock'] ?? 0) <= 0;

            return Scaffold(
              appBar: AppBar(
                title: Text(product.name),
                leading: IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.arrow_back, color: colorScheme.onSurface),
                ),
              ),
              body: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (product.imageUrl != null)
                            ProductImageGallery(
                              images: [product.imageUrl!],
                              productName: product.name,
                            ),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  product.name,
                                  style: textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                                SizedBox(height: 1.h),
                                Row(
                                  children: [
                                    if (product.isOrganic == true)
                                      Container(
                                        padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 0.5.h),
                                        decoration: BoxDecoration(
                                          color: AppTheme.successColor.withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(color: AppTheme.successColor.withOpacity(0.3)),
                                        ),
                                        child: Text(
                                          'ORGANIC',
                                          style: textTheme.bodySmall?.copyWith(
                                            fontWeight: FontWeight.w600,
                                            color: AppTheme.successColor,
                                            fontSize: 10.sp,
                                          ),
                                        ),
                                      ),
                                    if (product.isCertified == true) ...[
                                      SizedBox(width: 2.w),
                                      Container(
                                        padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 0.5.h),
                                        decoration: BoxDecoration(
                                          color: colorScheme.primary.withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(color: colorScheme.primary.withOpacity(0.3)),
                                        ),
                                        child: Text(
                                          'CERTIFIED',
                                          style: textTheme.bodySmall?.copyWith(
                                            fontWeight: FontWeight.w600,
                                            color: colorScheme.primary,
                                            fontSize: 10.sp,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 4.w),
                            child: Text(
                              'R${product.price.toStringAsFixed(2)}',
                              style: textTheme.titleLarge,
                            ),
                          ),
                          ProductPricingSection(
                            product: product.toJson(),
                            onQuantityChanged: _handleQuantityChanged,
                          ),
                          if (product.farmer != null)
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.h),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: _goToFarmProfile,
                                child: Container(
                                  padding: EdgeInsets.all(2.w),
                                  decoration: BoxDecoration(
                                    color: colorScheme.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: colorScheme.primary.withOpacity(0.15),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        backgroundImage: NetworkImage(
                                          product.farmer!.profileImage,
                                        ),
                                        radius: 22,
                                      ),
                                      SizedBox(width: 3.w),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              product.farmer!.farmName,
                                              style: textTheme.titleMedium?.copyWith(
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            Row(
                                              children: [
                                                Icon(Icons.star, color: Colors.amber, size: 16),
                                                SizedBox(width: 1.w),
                                                Text(
                                                  "${product.farmer!.rating}",
                                                  style: textTheme.bodySmall,
                                                ),
                                                SizedBox(width: 2.w),
                                                Text(
                                                  product.farmer!.distance ?? '',
                                                  style: textTheme.bodySmall?.copyWith(
                                                    color: colorScheme.primary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(Icons.chevron_right, color: colorScheme.primary)
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          if (product.description != null)
                            ProductDescriptionSection(description: product.description!),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.h),
                            child: Row(
                              children: [
                                Text(
                                  "Quantity",
                                  style: textTheme.titleMedium,
                                ),
                                const Spacer(),
                                IconButton(
                                  icon: Icon(Icons.remove_circle_outline),
                                  onPressed: _selectedQuantity > 1
                                      ? () => _handleQuantityChanged(_selectedQuantity - 1)
                                      : null,
                                ),
                                Text(
                                  '$_selectedQuantity',
                                  style: textTheme.titleMedium,
                                ),
                                IconButton(
                                  icon: Icon(Icons.add_circle_outline),
                                  onPressed: _selectedQuantity < (availability?['maxQuantity'] ?? 99)
                                      ? () => _handleQuantityChanged(_selectedQuantity + 1)
                                      : null,
                                ),
                                SizedBox(width: 2.w),
                                Text(
                                  product.unit ?? '',
                                  style: textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                          if (availability != null)
                            AvailabilitySection(availability: availability),
                          Padding(
                            key: _reviewsKey,
                            padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.h),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.star, color: Colors.amber, size: 20),
                                    SizedBox(width: 1.w),
                                    Text(
                                      "$averageRating (${totalReviews} reviews)",
                                      style: textTheme.titleMedium,
                                    ),
                                    const Spacer(),
                                    TextButton(
                                      onPressed: () {
                                        final context = _reviewsKey.currentContext;
                                        if (context != null) {
                                          Scrollable.ensureVisible(
                                            context,
                                            duration: const Duration(milliseconds: 400),
                                            curve: Curves.easeInOut,
                                            alignment: 0.1,
                                          );
                                        }
                                      },
                                      child: Text("See All Reviews"),
                                    ),
                                  ],
                                ),
                                ...reviews.take(2).map((review) => Padding(
                                      padding: EdgeInsets.only(top: 1.h),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Text(
                                                review.customerName ?? 'Customer',
                                                style: textTheme.bodyMedium?.copyWith(
                                                  fontWeight: FontWeight.w600),
                                              ),
                                              SizedBox(width: 2.w),
                                              Icon(Icons.star, color: Colors.amber, size: 16),
                                              Text(
                                                "${review.rating}",
                                                style: textTheme.bodySmall,
                                              ),
                                            ],
                                          ),
                                          SizedBox(height: 0.5.h),
                                          Text(
                                            review.content,
                                            style: textTheme.bodySmall,
                                          ),
                                        ],
                                      ),
                                    )),
                              ],
                            ),
                          ),
                          SizedBox(height: 20.h),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.all(4.w),
                    decoration: BoxDecoration(
                      color: colorScheme.surface,
                      boxShadow: [
                        BoxShadow(
                          color: colorScheme.shadow.withOpacity(0.1),
                          offset: const Offset(0, -2),
                          blurRadius: 8,
                          spreadRadius: 0,
                        ),
                      ],
                    ),
                    child: SafeArea(
                      child: isOutOfStock
                          ? Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed: null,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: colorScheme.onSurfaceVariant,
                                      padding: EdgeInsets.symmetric(vertical: 2.h),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: Text(
                                      'Out of Stock',
                                      style: textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: colorScheme.surface,
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(height: 2.h),
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton(
                                    onPressed: () {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                              'You will be notified when this product is back in stock'),
                                        ),
                                      );
                                    },
                                    style: OutlinedButton.styleFrom(
                                      padding: EdgeInsets.symmetric(vertical: 2.h),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: Text(
                                      'Notify When Available',
                                      style: textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: ElevatedButton(
                                    onPressed: () => _addToCart(product),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: colorScheme.primary,
                                      foregroundColor: colorScheme.onPrimary,
                                      padding: EdgeInsets.symmetric(vertical: 2.h),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.shopping_cart, color: colorScheme.onPrimary, size: 20),
                                        SizedBox(width: 2.w),
                                        Text(
                                          'Add to Cart',
                                          style: textTheme.titleMedium?.copyWith(
                                            fontWeight: FontWeight.w600,
                                            color: colorScheme.onPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                SizedBox(width: 3.w),
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () async {
                                      final user = supabase.auth.currentUser;
                                      if (user == null) {
                                        if (!mounted) return;
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('Please sign in to continue.')),
                                        );
                                        return;
                                      }
                                      try {
                                        await supabase.from('cart').upsert({
                                          'user_id': user.id,
                                          'product_id': product.id,
                                          'quantity': _selectedQuantity,
                                        });
                                        if (!mounted) return;
                                        Navigator.pushNamed(context, '/checkout');
                                      } catch (e) {
                                        if (!mounted) return;
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text('Failed to proceed: $e')),
                                        );
                                      }
                                    },
                                    style: OutlinedButton.styleFrom(
                                      padding: EdgeInsets.symmetric(vertical: 2.h),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      side: BorderSide(
                                          color: colorScheme.primary, width: 2),
                                    ),
                                    child: Text(
                                      'Buy Now',
                                      style: textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: colorScheme.primary,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}