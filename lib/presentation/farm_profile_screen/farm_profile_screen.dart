import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FarmProfileScreen extends StatefulWidget {
  const FarmProfileScreen({Key? key}) : super(key: key);

  @override
  State<FarmProfileScreen> createState() => _FarmProfileScreenState();
}

class _FarmProfileScreenState extends State<FarmProfileScreen> with SingleTickerProviderStateMixin {
  Map<String, dynamic>? farm;
  List<Map<String, dynamic>> products = [];
  List<Map<String, dynamic>> reviews = [];
  bool isLoading = true;
  String? errorMessage;
  bool isFavorite = false;
  String? _farmId;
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
    _shakeAnimation = Tween<double>(begin: 0, end: 16)
        .chain(CurveTween(curve: Curves.elasticIn))
        .animate(_shakeController);
    // farmId will be set in build, then fetch triggered if needed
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

  void _fetchFarmIfNeeded(String? farmId) {
    if (farmId != null && farmId != _farmId) {
      _farmId = farmId;
      _fetchFarm(farmId);
    }
  }

  Future<void> _fetchFarm(String farmId) async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });
    try {
      final supabase = Supabase.instance.client;
      final farmRes = await supabase.from('farms').select().eq('id', farmId).maybeSingle();
      if (farmRes == null) {
        setState(() {
          errorMessage = 'Farm not found.';
          isLoading = false;
        });
        _triggerError('Farm not found.');
        return;
      }
      final productsRes = await supabase.from('products').select().eq('farmer_id', farmId);
      final reviewsRes = await supabase.from('farm_reviews').select().eq('farm_id', farmId);
      setState(() {
        farm = farmRes;
        products = List<Map<String, dynamic>>.from(productsRes);
        reviews = List<Map<String, dynamic>>.from(reviewsRes);
        isFavorite = farmRes['is_favorite'] ?? false;
        isLoading = false;
      });
      _triggerSuccess('Farm loaded');
    } catch (e) {
      setState(() {
        errorMessage = 'Failed to load farm: $e';
        isLoading = false;
      });
      _triggerError('Failed to load farm: $e');
    }
  }

  void _toggleFavorite() {
    setState(() {
      isFavorite = !isFavorite;
    });
    HapticFeedback.selectionClick();
    _triggerSuccess(isFavorite ? 'Added to favorites' : 'Removed from favorites');
    // Optionally, update favorite status in Supabase
  }

  void _goToProductDetail(Map<String, dynamic> product) {
    HapticFeedback.selectionClick();
    Navigator.pushNamed(context, '/product-detail-screen', arguments: product['id']);
  }

  double get avgRating {
    if (reviews.isEmpty) return 0.0;
    final total = reviews.fold<double>(
        0.0, (sum, r) => sum + ((r['rating'] as num?)?.toDouble() ?? 0.0));
    return total / reviews.length;
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    final farmId = args is String
        ? args
        : (args is Map && args['farmId'] != null ? args['farmId'] : null);

    // Fetch farm if needed
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchFarmIfNeeded(farmId);
    });

    if (isLoading || farm == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(farm!['name'] ?? 'Farm Profile'),
        actions: [
          IconButton(
            icon: Icon(
              isFavorite ? Icons.favorite : Icons.favorite_border,
              color: Colors.red,
            ),
            onPressed: _toggleFavorite,
            tooltip: 'Favorite',
          ),
          IconButton(
            icon: const Icon(Icons.list_alt),
            tooltip: 'View All Products',
            onPressed: () {
              HapticFeedback.selectionClick();
              Navigator.pushNamed(
                context,
                '/product-list-screen',
                arguments: {
                  'category': farm!['category'],
                  'farmerId': farm!['id'],
                },
              );
            },
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: _shakeController,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(_shakeAnimation.value, 0),
            child: child,
          );
        },
        child: ListView(
          children: [
            if (_errorMessage != null || _successMessage != null)
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                transitionBuilder: (child, anim) =>
                    FadeTransition(opacity: anim, child: child),
                child: Padding(
                  key: ValueKey(_errorMessage ?? _successMessage),
                  padding: const EdgeInsets.symmetric(
                      vertical: 8.0, horizontal: 16.0),
                  child: Material(
                    color: _errorMessage != null
                        ? Colors.red[50]
                        : Colors.green[50],
                    borderRadius: BorderRadius.circular(8),
                    child: ListTile(
                      leading: Icon(
                          _errorMessage != null
                              ? Icons.error_outline
                              : Icons.check_circle_outline,
                          color: _errorMessage != null
                              ? Colors.red
                              : Colors.green),
                      title: Text(
                        _errorMessage ?? _successMessage ?? '',
                        style: TextStyle(
                          color: _errorMessage != null
                              ? Colors.red
                              : Colors.green,
                          fontWeight: FontWeight.w600,
                        ),
                        semanticsLabel: _errorMessage != null
                            ? 'Error: ${_errorMessage!}'
                            : 'Success: ${_successMessage!}',
                      ),
                    ),
                  ),
                ),
              ),
            // Header: Banner, logo, name, tagline
            Stack(
              children: [
                if (farm!['banner_url'] != null)
                  Image.network(
                    farm!['banner_url'],
                    width: double.infinity,
                    height: 180,
                    fit: BoxFit.cover,
                  ),
                Positioned(
                  left: 16,
                  bottom: 0,
                  child: CircleAvatar(
                    radius: 40,
                    backgroundImage: farm!['logo_url'] != null
                        ? NetworkImage(farm!['logo_url'])
                        : null,
                    backgroundColor: Colors.white,
                  ),
                ),
                Positioned(
                  left: 100,
                  bottom: 16,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        farm!['name'] ?? '',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          shadows: [Shadow(blurRadius: 2, color: Colors.black)],
                        ),
                      ),
                      if (farm!['tagline'] != null)
                        Text(
                          farm!['tagline'],
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.white70,
                            shadows: [Shadow(blurRadius: 2, color: Colors.black)],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Key Details
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (farm!['practices'] != null)
                        Chip(
                          label: Text(farm!['practices']),
                          avatar: const Icon(Icons.eco, color: Colors.green),
                        ),
                      const SizedBox(width: 8),
                      if (farm!['since'] != null)
                        Chip(
                          label: Text(farm!['since']),
                          avatar: const Icon(Icons.calendar_today, size: 18),
                        ),
                      const SizedBox(width: 8),
                      if (farm!['location'] != null)
                        Chip(
                          label: Text(farm!['location']),
                          avatar: const Icon(Icons.location_on, color: Colors.blue),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (farm!['description'] != null)
                    Text(
                      farm!['description'],
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // Products Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                'Products',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            SizedBox(
              height: 140,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                itemCount: products.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, idx) {
                  final product = products[idx];
                  return GestureDetector(
                    onTap: () => _goToProductDetail(product),
                    child: Container(
                      width: 120,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (product['image_url'] != null)
                            ClipRRect(
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                              child: Image.network(
                                product['image_url'],
                                height: 70,
                                width: 120,
                                fit: BoxFit.cover,
                              ),
                            ),
                          Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Text(
                              product['name'] ?? '',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8.0),
                            child: Text(
                              product['price'] != null ? '\$${product['price']}' : '',
                              style: const TextStyle(color: Colors.green),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
            // Reviews Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                'Reviews',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.star, color: Colors.amber),
                  const SizedBox(width: 4),
                  Text(
                    avgRating.toStringAsFixed(1),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 8),
                  Text('(${reviews.length} reviews)'),
                ],
              ),
            ),
            ...reviews.map<Widget>((review) {
              return ListTile(
                leading: CircleAvatar(child: Text((review['user_name'] ?? 'U')[0])),
                title: Text(review['user_name'] ?? ''),
                subtitle: Text(review['comment'] ?? ''),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(
                    5,
                    (i) => Icon(
                      i < ((review['rating'] as int?) ?? 0)
                          ? Icons.star
                          : Icons.star_border,
                      color: Colors.amber,
                      size: 18,
                    ),
                  ),
                ),
              );
            }).toList(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}