// Type-safe models for Supabase integration

class AppUser {
	final String id;
	final String email;
	final String? name;

	AppUser({required this.id, required this.email, this.name});

	factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
				id: json['id'] as String,
				email: json['email'] as String,
				name: json['name'] as String?,
			);
	Map<String, dynamic> toJson() => {
				'id': id,
				'email': email,
				'name': name,
			};
}

class Farmer {
	final String id;
	final String farmName;
	final String profileImage;
	final double rating;
	final String? distance;

	Farmer({
		required this.id,
		required this.farmName,
		required this.profileImage,
		required this.rating,
		this.distance,
	});

	factory Farmer.fromJson(Map<String, dynamic> json) => Farmer(
				id: json['id'] as String,
				farmName: json['farm_name'] as String,
				profileImage: json['profile_image'] as String,
				rating: (json['rating'] as num).toDouble(),
				distance: json['distance'] as String?,
			);
	Map<String, dynamic> toJson() => {
				'id': id,
				'farm_name': farmName,
				'profile_image': profileImage,
				'rating': rating,
				'distance': distance,
			};
}

class Product {
	final String id;
	final String name;
	final String? description;
	final double price;
	final String? imageUrl;
	final bool? isOrganic;
	final bool? isCertified;
	final String? unit;
	final Farmer? farmer;

	Product({
		required this.id,
		required this.name,
		this.description,
		required this.price,
		this.imageUrl,
		this.isOrganic,
		this.isCertified,
		this.unit,
		this.farmer,
	});

	factory Product.fromJson(Map<String, dynamic> json) => Product(
				id: json['id'] as String,
				name: json['name'] as String,
				description: json['description'] as String?,
				price: (json['price'] as num).toDouble(),
				imageUrl: json['image_url'] as String?,
				isOrganic: json['is_organic'] as bool?,
				isCertified: json['is_certified'] as bool?,
				unit: json['unit'] as String?,
				farmer: json['farmer'] != null ? Farmer.fromJson(json['farmer'] as Map<String, dynamic>) : null,
			);
	Map<String, dynamic> toJson() => {
				'id': id,
				'name': name,
				'description': description,
				'price': price,
				'image_url': imageUrl,
				'is_organic': isOrganic,
				'is_certified': isCertified,
				'unit': unit,
				'farmer': farmer?.toJson(),
			};
}

class CartItem {
	final String id;
	final String productId;
	final int quantity;
	final String userId;

	CartItem({
		required this.id,
		required this.productId,
		required this.quantity,
		required this.userId,
	});

	factory CartItem.fromJson(Map<String, dynamic> json) => CartItem(
				id: json['id'] as String,
				productId: json['product_id'] as String,
				quantity: json['quantity'] as int,
				userId: json['user_id'] as String,
			);
	Map<String, dynamic> toJson() => {
				'id': id,
				'product_id': productId,
				'quantity': quantity,
				'user_id': userId,
			};
}

class Order {
	final String id;
	final String userId;
	final double total;
	final String status;
	final DateTime createdAt;
	final double? subtotal;
	final double? tax;
	final double? deliveryFee;
	final String? deliveryAddress;
	final String? deliveryWindow;
	final int? currentStep;
	final List<String>? steps;

	Order({
		required this.id,
		required this.userId,
		required this.total,
		required this.status,
		required this.createdAt,
		this.subtotal,
		this.tax,
		this.deliveryFee,
		this.deliveryAddress,
		this.deliveryWindow,
		this.currentStep,
		this.steps,
	});

	factory Order.fromJson(Map<String, dynamic> json) => Order(
				id: json['id'] as String,
				userId: json['user_id'] as String,
				total: (json['total'] as num).toDouble(),
				status: json['status'] as String,
				createdAt: DateTime.parse(json['created_at'] as String),
				subtotal: json['subtotal'] != null ? (json['subtotal'] as num).toDouble() : null,
				tax: json['tax'] != null ? (json['tax'] as num).toDouble() : null,
				deliveryFee: json['delivery_fee'] != null ? (json['delivery_fee'] as num).toDouble() : null,
				deliveryAddress: json['delivery_address'] as String?,
				deliveryWindow: json['delivery_window'] as String?,
				currentStep: json['current_step'] as int?,
				steps: (json['steps'] as List?)?.map((e) => e.toString()).toList(),
			);
	Map<String, dynamic> toJson() => {
				'id': id,
				'user_id': userId,
				'total': total,
				'status': status,
				'created_at': createdAt.toIso8601String(),
				if (subtotal != null) 'subtotal': subtotal,
				if (tax != null) 'tax': tax,
				if (deliveryFee != null) 'delivery_fee': deliveryFee,
				if (deliveryAddress != null) 'delivery_address': deliveryAddress,
				if (deliveryWindow != null) 'delivery_window': deliveryWindow,
				if (currentStep != null) 'current_step': currentStep,
				if (steps != null) 'steps': steps,
			};
}

class Review {
	final String id;
	final String productId;
	final String userId;
	final String content;
	final int rating;
	final DateTime createdAt;
	final String? customerName;

	Review({
		required this.id,
		required this.productId,
		required this.userId,
		required this.content,
		required this.rating,
		required this.createdAt,
		this.customerName,
	});

	factory Review.fromJson(Map<String, dynamic> json) => Review(
				id: json['id'] as String,
				productId: json['product_id'] as String,
				userId: json['user_id'] as String,
				content: json['content'] as String,
				rating: json['rating'] as int,
				createdAt: DateTime.parse(json['created_at'] as String),
				customerName: json['customer_name'] as String?,
			);
	Map<String, dynamic> toJson() => {
				'id': id,
				'product_id': productId,
				'user_id': userId,
				'content': content,
				'rating': rating,
				'created_at': createdAt.toIso8601String(),
				'customer_name': customerName,
			};
}
