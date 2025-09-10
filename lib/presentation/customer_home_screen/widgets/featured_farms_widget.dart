import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'package:shimmer/shimmer.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../widgets/custom_image_widget.dart';

class Farm {
  final String id;
  final String name;
  final String? location;
  final double? size;
  final List<String>? crops;
  final DateTime? established;
  final String? description;
  final String? imageurl;
  final double? rating;
  final double? distance;
  final String? category;
  final dynamic products;
  final int? price;
  final double? latitude;
  final double? longitude;
  final String? story;
  final List<String>? practicelabels;
  final List<String>? imageurls;
  final bool? isfavorite;
  final String? farmerid;

  Farm({
    required this.id,
    required this.name,
    this.location,
    this.size,
    this.crops,
    this.established,
    this.description,
    this.imageurl,
    this.rating,
    this.distance,
    this.category,
    this.products,
    this.price,
    this.latitude,
    this.longitude,
    this.story,
    this.practicelabels,
    this.imageurls,
    this.isfavorite,
    this.farmerid,
  });

  factory Farm.fromJson(Map<String, dynamic> json) => Farm(
        id: json['id'].toString(),
        name: json['name'] ?? '',
        location: json['location'],
        size: (json['size'] as num?)?.toDouble(),
        crops: (json['crops'] as List?)?.map((e) => e.toString()).toList(),
        established: json['established'] != null ? DateTime.tryParse(json['established']) : null,
        description: json['description'],
        imageurl: json['imageurl'],
        rating: (json['rating'] as num?)?.toDouble(),
        distance: (json['distance'] as num?)?.toDouble(),
        category: json['category'],
        products: json['products'],
        price: json['price'],
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
        story: json['story'],
        practicelabels: (json['practicelabels'] as List?)?.map((e) => e.toString()).toList(),
        imageurls: (json['imageurls'] as List?)?.map((e) => e.toString()).toList(),
        isfavorite: json['isfavorite'],
        farmerid: json['farmerid']?.toString(),
      );
}

class FeaturedFarmsWidget extends StatefulWidget {
  final void Function(String farmId)? onFarmTapped;

  const FeaturedFarmsWidget({Key? key, this.onFarmTapped}) : super(key: key);

  @override
  State<FeaturedFarmsWidget> createState() => _FeaturedFarmsWidgetState();
}

class _FeaturedFarmsWidgetState extends State<FeaturedFarmsWidget> {
  bool _loading = true;
  String? _error;
  List<Farm> _farms = [];

  @override
  void initState() {
    super.initState();
    _fetchFarms();
  }

  Future<void> _fetchFarms() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await Supabase.instance.client.from('farms').select();
      _farms = (response as List)
          .map((json) => Farm.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      _error = e.toString();
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (_loading) {
      return SizedBox(
        height: 180,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: 4.w),
          itemCount: 2,
          separatorBuilder: (context, index) => SizedBox(width: 4.w),
          itemBuilder: (context, index) => Shimmer.fromColors(
            baseColor: Colors.grey[300]!,
            highlightColor: Colors.grey[100]!,
            child: Container(
              width: 70.w,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      );
    }
    if (_error != null) {
      return SizedBox(
        height: 180,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Failed to load farms', style: TextStyle(color: Colors.red)),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: _fetchFarms,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    if (_farms.isEmpty) {
      return SizedBox(
        height: 180,
        child: Center(child: Text('No farms available')),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 4.w),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Featured Farms",
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pushNamed(context, '/product-listing-screen');
                },
                child: Text(
                  "View All",
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 1.h),
        SizedBox(
          height: 25.h,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: 4.w),
            itemCount: _farms.length,
            separatorBuilder: (context, index) => SizedBox(width: 4.w),
            itemBuilder: (context, index) {
              final farm = _farms[index];
              return _buildFarmCard(context, farm, theme, colorScheme);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFarmCard(BuildContext context, Farm farm, ThemeData theme, ColorScheme colorScheme) {
    return GestureDetector(
      onTap: () {
        if (widget.onFarmTapped != null) {
          widget.onFarmTapped!(farm.id);
        }
      },
      child: Container(
        width: 70.w,
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: colorScheme.shadow.withOpacity(0.1),
              offset: const Offset(0, 2),
              blurRadius: 8,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Farm image
            Container(
              height: 15.h,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                color: colorScheme.surfaceContainerHighest,
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                child: CustomImageWidget(
                  imageUrl: farm.imageurl ?? '',
                  width: double.infinity,
                  height: 15.h,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            // Farm details
            Flexible(
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: SingleChildScrollView(
                  scrollDirection: Axis.vertical,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              farm.name,
                              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.star, color: Colors.amber, size: 18),
                          const SizedBox(width: 4),
                          Text(
                            (farm.rating ?? 0.0).toStringAsFixed(1),
                            style: theme.textTheme.bodyMedium,
                          ),
                          const Spacer(),
                          Icon(Icons.location_on, size: 16, color: colorScheme.primary),
                          const SizedBox(width: 2),
                          Text(
                            farm.distance != null ? '${farm.distance!.toStringAsFixed(1)} km' : '',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}