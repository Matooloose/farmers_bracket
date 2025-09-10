import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';


// Placeholder imports for missing widgets and data models
// Replace these with your actual implementations
// import 'package:your_app/widgets/custom_error_widget.dart';
// import 'package:your_app/widgets/product_card.dart';
// import 'package:your_app/screens/filter_screen.dart';
// import 'package:your_app/models/product.dart';
// import 'package:your_app/services/product_service.dart';

class ProductListingScreen extends StatefulWidget {
  const ProductListingScreen({super.key});

  @override
  State<ProductListingScreen> createState() => _ProductListingScreenState();
}

class _ProductListingScreenState extends State<ProductListingScreen> {
  final ScrollController _scrollController = ScrollController();
  final List<Product> _products = [];
  bool _isLoading = false;
  bool _hasMore = true;
  String? _errorMessage;
  int _page = 0;
  final int _pageSize = 20;
  Map<String, dynamic> _filters = {};

  @override
  void initState() {
    super.initState();
    _fetchProducts();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchProducts({bool refresh = false}) async {
    if (_isLoading || (!_hasMore && !refresh)) return;
    setState(() {
      _isLoading = true;
      if (refresh) {
        _page = 0;
        _hasMore = true;
        _products.clear();
      }
    });
    try {
      // Replace with your actual product fetching logic (e.g., Supabase query)
      final List<Product> fetched = await ProductService.fetchProducts(
        page: _page,
        pageSize: _pageSize,
        filters: _filters,
      );
      setState(() {
        _products.addAll(fetched);
        _hasMore = fetched.length == _pageSize;
        _page++;
        _errorMessage = null;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load products. Please try again.';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        !_isLoading &&
        _hasMore) {
      _fetchProducts();
    }
  }

  Future<void> _openFilterScreen() async {
    // Replace with your actual filter screen navigation
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      builder: (context) => const FilterScreen(),
    );
    if (result != null) {
      setState(() {
        _filters = result;
      });
      _fetchProducts(refresh: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        Navigator.of(context).maybePop();
        return true;
      },
      child: Scaffold(
        appBar: AppBar(
          leading: const BackButton(),
          title: const Text('All Products'),
          actions: [
            IconButton(
              icon: const Icon(Icons.filter_list),
              tooltip: 'Filter',
              onPressed: _openFilterScreen,
            ),
          ],
        ),
        body: _errorMessage != null
            ? CustomErrorWidget(message: _errorMessage!)
            : _products.isEmpty && !_isLoading
                ? CustomErrorWidget(
                    message: 'No products found. Try adjusting your filters.',
                  )
                : RefreshIndicator(
                    onRefresh: () => _fetchProducts(refresh: true),
                    child: GridView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(12),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 0.75,
                      ),
                      itemCount: _products.length + (_hasMore ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index < _products.length) {
                          final product = _products[index];
                          return ProductCard(
                            product: product,
                            onAddToCart: () {
                              // Implement add to cart logic
                            },
                          );
                        } else {
                          // Loader at the end for pagination
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(16.0),
                              child: CircularProgressIndicator(),
                            ),
                          );
                        }
                      },
                    ),
                  ),
      ),
    );
  }
}

// Placeholder Product model
class Product {
  final String id;
  final String name;
  final String imageUrl;
  final double price;
  final String unit;
  final String farmName;

  Product({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.price,
    required this.unit,
    required this.farmName,
  });
}

// Placeholder ProductService
class ProductService {
  static Future<List<Product>> fetchProducts({
    required int page,
    required int pageSize,
    required Map<String, dynamic> filters,
  }) async {
    final supabase = Supabase.instance.client;
  var query = supabase.from('products') as PostgrestFilterBuilder;
    // Apply filters if any
    filters.forEach((key, value) {
      if (value != null && value.toString().isNotEmpty) {
        query = query.eq(key, value);
      }
    });
    final data = await query
        .select()
        .range(page * pageSize, (page + 1) * pageSize - 1);
    if (data.isEmpty) return [];
    return List<Product>.from(data.map((item) => Product(
      id: item['id'].toString(),
      name: item['name'] ?? '',
      imageUrl: item['image_url'] ?? '',
      price: (item['price'] as num?)?.toDouble() ?? 0.0,
      unit: item['unit'] ?? '',
      farmName: item['farm_name'] ?? '',
    )));
  }
}

// Placeholder ProductCard widget
class ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback onAddToCart;

  const ProductCard({
    super.key,
    required this.product,
    required this.onAddToCart,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Image.network(
              product.imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  const Icon(Icons.broken_image, size: 48),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Text(product.name, style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Text('${product.price.toStringAsFixed(2)} / ${product.unit}'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Text(product.farmName, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: ElevatedButton(
              onPressed: onAddToCart,
              child: const Text('Add to Cart'),
            ),
          ),
        ],
      ),
    );
  }
}

// Placeholder CustomErrorWidget
class CustomErrorWidget extends StatelessWidget {
  final String message;

  const CustomErrorWidget({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        message,
        style: const TextStyle(color: Colors.red, fontSize: 16),
        textAlign: TextAlign.center,
      ),
    );
  }
}

// Placeholder FilterScreen
class FilterScreen extends StatelessWidget {
  const FilterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Replace with your actual filter UI
    return Padding(
      padding: MediaQuery.of(context).viewInsets,
      child: SizedBox(
        height: 300,
        child: Column(
          children: [
            const SizedBox(height: 16),
            const Text('Filter Products', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const Spacer(),
            ElevatedButton(
              onPressed: () {
                // Return dummy filters
                Navigator.of(context).pop({'category': 'Fruits'});
              },
              child: const Text('Apply Filter'),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}