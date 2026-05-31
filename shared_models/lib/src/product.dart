// lib/models/product.dart

class Product {
  final String id;
  final String wholesalerId;
  final String? businessId;
  final String name;
  final String? category;
  final String? description;
  final String? brand;
  final String? unit;
  final double price;
  final int quantity; // also known as stock
  final int minimumOrder;
  final double discount;
  final bool isAvailable;
  final String? imageUrl;
  final DateTime? createdAt;

  Product({
    required this.id,
    required this.wholesalerId,
    this.businessId,
    required this.name,
    this.category,
    this.description,
    this.brand,
    this.unit,
    required this.price,
    required this.quantity,
    this.minimumOrder = 1,
    this.discount = 0.0,
    this.isAvailable = true,
    this.imageUrl,
    this.createdAt,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] as String,
      wholesalerId: json['wholesaler_id'] as String,
      businessId: json['business_id'] as String?,
      name: json['name'] as String,
      category: json['category'] as String?,
      description: json['description'] as String?,
      brand: json['brand'] as String?,
      unit: json['unit'] as String?,
      price: (json['price'] as num).toDouble(),
      quantity: json['quantity'] as int,
      minimumOrder: json['minimumOrder'] as int? ?? 1,
      discount: (json['discount'] as num?)?.toDouble() ?? 0.0,
      isAvailable: json['isAvailable'] as bool? ?? true,
      imageUrl: json['imageUrl'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'wholesaler_id': wholesalerId,
        'business_id': businessId,
        'name': name,
        'category': category,
        'description': description,
        'brand': brand,
        'unit': unit,
        'price': price,
        'quantity': quantity,
        'minimumOrder': minimumOrder,
        'discount': discount,
        'isAvailable': isAvailable,
        'imageUrl': imageUrl,
        if (createdAt != null) 'created_at': createdAt?.toIso8601String(),
      };

  Product copyWith({
    String? id,
    String? wholesalerId,
    String? businessId,
    String? name,
    String? category,
    String? description,
    String? brand,
    String? unit,
    double? price,
    int? quantity,
    int? minimumOrder,
    double? discount,
    bool? isAvailable,
    String? imageUrl,
    DateTime? createdAt,
  }) {
    return Product(
      id: id ?? this.id,
      wholesalerId: wholesalerId ?? this.wholesalerId,
      businessId: businessId ?? this.businessId,
      name: name ?? this.name,
      category: category ?? this.category,
      description: description ?? this.description,
      brand: brand ?? this.brand,
      unit: unit ?? this.unit,
      price: price ?? this.price,
      quantity: quantity ?? this.quantity,
      minimumOrder: minimumOrder ?? this.minimumOrder,
      discount: discount ?? this.discount,
      isAvailable: isAvailable ?? this.isAvailable,
      imageUrl: imageUrl ?? this.imageUrl,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
