import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class FilterScreen extends StatefulWidget {
  const FilterScreen({Key? key}) : super(key: key);

  @override
  State<FilterScreen> createState() => _FilterScreenState();
}

class _FilterScreenState extends State<FilterScreen> {
  // Sort options
  String _sortBy = 'Price: Low to High';
  final List<String> _sortOptions = [
    'Price: Low to High',
    'Price: High to Low',
    'Name',
    'Distance',
    'Newest',
  ];

  // Categories
  final List<String> _categories = [
    'Fruits',
    'Vegetables',
    'Dairy',
    'Grains',
    'Meat',
  ];
  final Set<String> _selectedCategories = {};

  // Farm Practices
  final List<String> _practices = [
    'Organic',
    'Non-GMO',
    'Sustainable',
    'Regenerative',
  ];
  final Set<String> _selectedPractices = {};

  // Price Range
  double _minPrice = 0;
  double _maxPrice = 100;
  RangeValues _priceRange = const RangeValues(10, 90);

  // Distance
  double _distance = 25;

  void _resetFilters() {
    HapticFeedback.selectionClick();
    setState(() {
      _sortBy = _sortOptions[0];
      _selectedCategories.clear();
      _selectedPractices.clear();
      _priceRange = const RangeValues(10, 90);
      _distance = 25;
    });
  }

  void _applyFilters() {
    HapticFeedback.lightImpact();
    Navigator.of(context).pop({
      'sortBy': _sortBy,
      'categories': _selectedCategories.toList(),
      'practices': _selectedPractices.toList(),
      'priceRange': [_priceRange.start, _priceRange.end],
      'distance': _distance,
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Filter Products'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () {
              HapticFeedback.selectionClick();
              Navigator.of(context).pop();
            },
            tooltip: 'Close',
          )
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Sort By
            const Text('Sort By', style: TextStyle(fontWeight: FontWeight.bold)),
            ..._sortOptions.map((option) => RadioListTile<String>(
                  title: Text(option),
                  value: option,
                  groupValue: _sortBy,
                  onChanged: (value) {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _sortBy = value!;
                    });
                  },
                  autofocus: option == _sortBy,
                )),
            const Divider(),

            // Categories
            const Text('Categories', style: TextStyle(fontWeight: FontWeight.bold)),
            ..._categories.map((cat) => CheckboxListTile(
                  title: Text(cat),
                  value: _selectedCategories.contains(cat),
                  onChanged: (checked) {
                    HapticFeedback.selectionClick();
                    setState(() {
                      if (checked == true) {
                        _selectedCategories.add(cat);
                      } else {
                        _selectedCategories.remove(cat);
                      }
                    });
                  },
                  controlAffinity: ListTileControlAffinity.leading,
                )),
            const Divider(),

            // Farm Practices
            const Text('Farm Practices', style: TextStyle(fontWeight: FontWeight.bold)),
            ..._practices.map((practice) => CheckboxListTile(
                  title: Text(practice),
                  value: _selectedPractices.contains(practice),
                  onChanged: (checked) {
                    HapticFeedback.selectionClick();
                    setState(() {
                      if (checked == true) {
                        _selectedPractices.add(practice);
                      } else {
                        _selectedPractices.remove(practice);
                      }
                    });
                  },
                  controlAffinity: ListTileControlAffinity.leading,
                )),
            const Divider(),

            // Price Range
            const Text('Price Range', style: TextStyle(fontWeight: FontWeight.bold)),
            RangeSlider(
              min: _minPrice,
              max: _maxPrice,
              divisions: 20,
              values: _priceRange,
              labels: RangeLabels(
                '\$${_priceRange.start.round()}',
                '\$${_priceRange.end.round()}',
              ),
              onChanged: (values) {
                HapticFeedback.selectionClick();
                setState(() {
                  _priceRange = values;
                });
              },
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('\$${_minPrice.round()}'),
                Text('\$${_maxPrice.round()}'),
              ],
            ),
            const Divider(),

            // Distance
            const Text('Distance', style: TextStyle(fontWeight: FontWeight.bold)),
            Slider(
              min: 1,
              max: 100,
              divisions: 20,
              value: _distance,
              label: '${_distance.round()} km',
              onChanged: (value) {
                HapticFeedback.selectionClick();
                setState(() {
                  _distance = value;
                });
              },
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [
                Text('1 km'),
                Text('100 km'),
              ],
            ),
            const SizedBox(height: 24),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _resetFilters,
                    child: const Text('Reset'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _applyFilters,
                    child: const Text('Apply Filters'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}