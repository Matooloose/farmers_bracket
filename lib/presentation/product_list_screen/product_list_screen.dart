import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shimmer/shimmer.dart';
import '../../core/models.dart';

class ProductListScreen extends StatefulWidget {
  final String? category;
  final String? farmerId;
  final double? minPrice;
  final double? maxPrice;
  final bool? isOrganic;
  final bool? isCertified;
  const ProductListScreen({
    Key? key,
    this.category,
    this.farmerId,
    this.minPrice,
    this.maxPrice,
    this.isOrganic,
    this.isCertified,
  }) : super(key: key);

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen>
    with TickerProviderStateMixin {
  late AnimationController _errorShakeController;
  late Animation<double> _errorShakeAnimation;
  final TextEditingController _categoryController = TextEditingController();
  final TextEditingController _farmerIdController = TextEditingController();
  final TextEditingController _minPriceController = TextEditingController();
  final TextEditingController _maxPriceController = TextEditingController();
  List<Product> products = [];
  bool isLoading = true;
  String? errorMessage;
  int page = 0;
  final int pageSize = 20;
  bool hasMore = true;
  bool isLoadingMore = false;
  final ScrollController _scrollController = ScrollController();

  String? _category;
  String? _farmerId;
  double? _minPrice;
  double? _maxPrice;
  bool? _isOrganic;
  bool? _isCertified;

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
    _category = widget.category;
    _farmerId = widget.farmerId;
    _minPrice = widget.minPrice;
    _maxPrice = widget.maxPrice;
    _isOrganic = widget.isOrganic;
    _isCertified = widget.isCertified;
    _fetchProducts(reset: true);
    _scrollController.addListener(_onScroll);

    _categoryController.text = _category ?? '';
    _farmerIdController.text = _farmerId ?? '';
    _minPriceController.text = _minPrice?.toString() ?? '';
    _maxPriceController.text = _maxPrice?.toString() ?? '';
  }

  @override
  void dispose() {
    _categoryController.dispose();
    _farmerIdController.dispose();
    _minPriceController.dispose();
    _maxPriceController.dispose();
    _scrollController.dispose();
    _errorShakeController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        hasMore &&
        !isLoadingMore &&
        !isLoading) {
      _fetchProducts();
    }
  }

  Future<void> _fetchProducts({bool reset = false}) async {
    if (reset) {
      setState(() {
        isLoading = true;
        errorMessage = null;
        products = [];
        page = 0;
        hasMore = true;
      });
    } else {
      setState(() {
        isLoadingMore = true;
      });
    }
    try {
      final supabase = Supabase.instance.client;
      var query = supabase.from('products').select();
      if (_category != null && _category!.isNotEmpty && _category != 'All') {
        query = query.eq('category', _category as Object);
      }
      if (_farmerId != null && _farmerId!.isNotEmpty) {
        query = query.eq('farmer_id', _farmerId as Object);
      }
      if (_minPrice != null) {
        query = query.gte('price', _minPrice!);
      }
      if (_maxPrice != null) {
        query = query.lte('price', _maxPrice!);
      }
      if (_isOrganic != null) {
        query = query.eq('is_organic', _isOrganic!);
      }
      if (_isCertified != null) {
        query = query.eq('is_certified', _isCertified!);
      }
      final res =
          await query.range(page * pageSize, (page + 1) * pageSize - 1);
      final fetched = (res as List)
          .map((json) => Product.fromJson(json as Map<String, dynamic>))
          .toList();
      setState(() {
        if (reset) {
          products = fetched;
        } else {
          products.addAll(fetched);
        }
        hasMore = fetched.length == pageSize;
        if (hasMore) page++;
        isLoading = false;
        isLoadingMore = false;
      });
    } catch (e) {
      setState(() {
        products = [];
        errorMessage = null;
        isLoading = false;
        isLoadingMore = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map &&
        (_category == null &&
            _farmerId == null &&
            _minPrice == null &&
            _maxPrice == null &&
            _isOrganic == null &&
            _isCertified == null)) {
      setState(() {
        _category = args['category'] as String?;
        _farmerId = args['farmerId'] as String?;
        _minPrice = args['minPrice'] is double
            ? args['minPrice']
            : (args['minPrice'] is num
                ? (args['minPrice'] as num).toDouble()
                : null);
        _maxPrice = args['maxPrice'] is double
            ? args['maxPrice']
            : (args['maxPrice'] is num
                ? (args['maxPrice'] as num).toDouble()
                : null);
        _isOrganic = args['isOrganic'] as bool?;
        _isCertified = args['isCertified'] as bool?;
      });
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(_category ?? 'Products'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            tooltip: 'Filter',
            onPressed: () async {
              HapticFeedback.selectionClick();
              final result =
                  await showModalBottomSheet<Map<String, dynamic>>(
                context: context,
                builder: (context) {
                  bool isOrganic = _isOrganic ?? false;
                  bool isCertified = _isCertified ?? false;
                  return StatefulBuilder(
                    builder: (context, setState) {
                      return Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextField(
                                decoration: const InputDecoration(
                                    labelText: 'Category'),
                                controller: _categoryController,
                              ),
                              TextField(
                                decoration: const InputDecoration(
                                    labelText: 'Farmer ID'),
                                controller: _farmerIdController,
                              ),
                              TextField(
                                decoration: const InputDecoration(
                                    labelText: 'Min Price'),
                                keyboardType: TextInputType.number,
                                controller: _minPriceController,
                              ),
                              TextField(
                                decoration: const InputDecoration(
                                    labelText: 'Max Price'),
                                keyboardType: TextInputType.number,
                                controller: _maxPriceController,
                              ),
                              SwitchListTile(
                                title: const Text('Organic'),
                                value: isOrganic,
                                onChanged: (v) =>
                                    setState(() => isOrganic = v),
                              ),
                              SwitchListTile(
                                title: const Text('Certified'),
                                value: isCertified,
                                onChanged: (v) =>
                                    setState(() => isCertified = v),
                              ),
                              ElevatedButton(
                                onPressed: () {
                                  HapticFeedback.selectionClick();
                                  Navigator.pop(context, {
                                    'category': _categoryController.text,
                                    'farmerId': _farmerIdController.text,
                                    'minPrice': double.tryParse(
                                        _minPriceController.text),
                                    'maxPrice': double.tryParse(
                                        _maxPriceController.text),
                                    'isOrganic': isOrganic,
                                    'isCertified': isCertified,
                                  });
                                },
                                child: const Text('Apply'),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              );
              if (result != null) {
                setState(() {
                  _category = result['category'] as String?;
                  _farmerId = result['farmerId'] as String?;
                  _minPrice = result['minPrice'] is double
                      ? result['minPrice']
                      : (result['minPrice'] is num
                          ? (result['minPrice'] as num).toDouble()
                          : null);
                  _maxPrice = result['maxPrice'] is double
                      ? result['maxPrice']
                      : (result['maxPrice'] is num
                          ? (result['maxPrice'] as num).toDouble()
                          : null);
                  _isOrganic = result['isOrganic'] as bool?;
                  _isCertified = result['isCertified'] as bool?;
                });
                _fetchProducts(reset: true);
              }
            },
          ),
        ],
      ),
      body: isLoading
          ? ListView.separated(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.all(16.w),
              itemCount: 8,
              separatorBuilder: (_, __) => SizedBox(height: 16.h),
              itemBuilder: (context, index) => Semantics(
                label: 'Loading product',
                child: Shimmer.fromColors(
                  baseColor: Colors.grey[300]!,
                  highlightColor: Colors.grey[100]!,
                  child: ListTile(
                    leading: Container(
                      width: 56.w,
                      height: 56.w,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    title: Container(
                      height: 16.h,
                      width: 120.w,
                      color: Colors.white,
                    ),
                    subtitle: Container(
                      height: 14.h,
                      width: 80.w,
                      color: Colors.white,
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
                        offset: Offset(
                            offset *
                                (_errorShakeController.status ==
                                        AnimationStatus.forward
                                    ? 1
                                    : 0),
                            0),
                        child: Semantics(
                          label: 'Error: ${errorMessage ?? ''}',
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(errorMessage!,
                                  style: const TextStyle(
                                      color: Colors.red,
                                      fontWeight: FontWeight.w600)),
                              SizedBox(height: 16.h),
                              ElevatedButton(
                                onPressed: () {
                                  HapticFeedback.selectionClick();
                                  _errorShakeController.forward(from: 0);
                                  _fetchProducts(reset: true);
                                },
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                )
              : products.isEmpty
                  ? Center(
                      child: Semantics(
                        label: 'No products found',
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.search_off,
                                size: 64, color: Colors.grey[400]),
                            SizedBox(height: 16.h),
                            const Text('No products found.',
                                style: TextStyle(fontSize: 18)),
                            SizedBox(height: 8.h),
                            Text('Try adjusting your filters or search.',
                                style: TextStyle(color: Colors.grey)),
                          ],
                        ),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () => _fetchProducts(reset: true),
                      child: ListView.builder(
                        controller: _scrollController,
                        physics: const BouncingScrollPhysics(),
                        itemCount: products.length + (hasMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index >= products.length) {
                            return Padding(
                              padding: EdgeInsets.symmetric(vertical: 16.h),
                              child: Semantics(
                                label: 'Loading more products',
                                child: Shimmer.fromColors(
                                  baseColor: Colors.grey[300]!,
                                  highlightColor: Colors.grey[100]!,
                                  child: ListTile(
                                    leading: Container(
                                      width: 56.w,
                                      height: 56.w,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    title: Container(
                                      height: 16.h,
                                      width: 120.w,
                                      color: Colors.white,
                                    ),
                                    subtitle: Container(
                                      height: 14.h,
                                      width: 80.w,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }
                          final product = products[index];
                          return Semantics(
                            label:
                                'Product: ${product.name}, price R${product.price.toStringAsFixed(2)}',
                            button: true,
                            child: ListTile(
                              leading: product.imageUrl != null
                                  ? Image.network(product.imageUrl!,
                                      width: 56.w,
                                      height: 56.w,
                                      fit: BoxFit.cover)
                                  : const Icon(Icons.image, size: 56),
                              title: Text(product.name),
                              subtitle:
                                  Text('R${product.price.toStringAsFixed(2)}'),
                              onTap: () {
                                HapticFeedback.selectionClick();
                                Navigator.pushNamed(
                                    context, '/product-detail-screen',
                                    arguments: product.id);
                              },
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}