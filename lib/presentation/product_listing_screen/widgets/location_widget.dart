import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'package:geolocator/geolocator.dart';
import '../../../core/app_export.dart';

class LocationWidget extends StatefulWidget {
  final TextEditingController locationController;
  final bool deliveryAvailable;
  final Function(bool) onDeliveryChanged;
  final bool pickupOnly;
  final Function(bool) onPickupChanged;
  final TextEditingController deliveryAreaController;

  const LocationWidget({
    super.key,
    required this.locationController,
    required this.deliveryAvailable,
    required this.onDeliveryChanged,
    required this.pickupOnly,
    required this.onPickupChanged,
    required this.deliveryAreaController,
  });

  @override
  State<LocationWidget> createState() => _LocationWidgetState();
}

class _LocationWidgetState extends State<LocationWidget> {
  final List<String> deliveryAreas = [
    "Within 5 miles",
    "Within 10 miles",
    "Within 15 miles",
    "Within 25 miles",
    "County-wide",
    "State-wide",
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Location & Delivery',
          style: AppTheme.lightTheme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: 3.h),
        _buildLocationField(),
        SizedBox(height: 3.h),
        _buildDeliveryOptions(),
        if (widget.deliveryAvailable && !widget.pickupOnly) ...[
          SizedBox(height: 3.h),
          _buildDeliveryAreaField(),
        ],
      ],
    );
  }

  Widget _buildLocationField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Farm/Pickup Location',
          style: AppTheme.lightTheme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: 1.h),
        TextFormField(
          controller: widget.locationController,
          decoration: InputDecoration(
            hintText: 'Enter your farm address or pickup location',
            prefixIcon: CustomIconWidget(
              iconName: 'location_on',
              color: AppTheme.lightTheme.colorScheme.onSurfaceVariant,
              size: 20,
            ),
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  onPressed: () async {
                    LocationPermission permission = await Geolocator.checkPermission();
                    if (permission == LocationPermission.denied) {
                      permission = await Geolocator.requestPermission();
                      if (permission == LocationPermission.denied) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Location permission denied.')),
                        );
                        _showManualSearchDialog();
                        return;
                      }
                    }
                    if (permission == LocationPermission.deniedForever) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Location permissions are permanently denied.')),
                      );
                      _showManualSearchDialog();
                      return;
                    }
                    try {
                      Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
                      widget.locationController.text =
                          'Lat: ${position.latitude}, Lng: ${position.longitude}';
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Failed to get location: $e')),
                      );
                      _showManualSearchDialog();
                    }
                  },
                  icon: Icon(Icons.my_location),
                ),
                IconButton(
                  onPressed: _showManualSearchDialog,
                  icon: Icon(Icons.search),
                  tooltip: 'Search for place',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showManualSearchDialog() {
    final manualController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Enter Location'),
          content: TextField(
            controller: manualController,
            decoration: InputDecoration(hintText: 'Type address or place name'),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                widget.locationController.text = manualController.text;
                Navigator.of(context).pop();
              },
              child: Text('Set Location'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDeliveryOptions() {
    return Row(
      children: [
        Checkbox(
          value: widget.deliveryAvailable,
          onChanged: (value) {
            if (value != null) widget.onDeliveryChanged(value);
          },
        ),
        Text('Delivery Available'),
        SizedBox(width: 4.w),
        Checkbox(
          value: widget.pickupOnly,
          onChanged: (value) {
            if (value != null) widget.onPickupChanged(value);
          },
        ),
        Text('Pickup Only'),
      ],
    );
  }

  Widget _buildDeliveryAreaField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Delivery Area',
          style: AppTheme.lightTheme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: 1.h),
        DropdownButtonFormField<String>(
          initialValue: widget.deliveryAreaController.text.isNotEmpty
              ? widget.deliveryAreaController.text
              : null,
          items: deliveryAreas
              .map((area) => DropdownMenuItem(
                    value: area,
                    child: Text(area),
                  ))
              .toList(),
          onChanged: (value) {
            if (value != null) {
              widget.deliveryAreaController.text = value;
            }
          },
          decoration: InputDecoration(
            hintText: 'Select delivery area',
          ),
        ),
      ],
    );
  }
}