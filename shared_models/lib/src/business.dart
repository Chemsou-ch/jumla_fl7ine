// lib/models/business.dart

class Business {
  final String id;
  final String storeName;
  final String wilaya;
  final String? category;
  final String? business_number;
  final String? full_address;
  final String? imageUrl;
  final DateTime? createdAt;

  Business({
    required this.id,
    required this.storeName,
    required this.wilaya,
    this.category,
    this.business_number,
    this.full_address,
    this.imageUrl,
    this.createdAt,
  });

  factory Business.fromJson(Map<String, dynamic> json) {
    return Business(
      id: json['id'] as String,
      storeName: json['store_name'] as String,
      wilaya: json['wilaya'] as String,
      business_number: json['business_number'] as String,
      full_address: json['full_address'] as String,
      category: json['category'] as String?,
      imageUrl: json['image_url'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'store_name': storeName,
        'wilaya': wilaya,
        'business_number': business_number,
        'full_address': full_address,
        'category': category,
        'image_url': imageUrl,
      };
  Business copyWith({
    String? id,
    String? storeName,
    String? wilaya,
    String? category,
    String? business_number,
    String? full_address,
    String? imageUrl,
    DateTime? createdAt,
  }) {
    return Business(
      id: id ?? this.id,
      storeName: storeName ?? this.storeName,
      wilaya: wilaya ?? this.wilaya,
      category: category ?? this.category,
      business_number: business_number ?? this.business_number,
      full_address: full_address ?? this.full_address,
      imageUrl: imageUrl ?? this.imageUrl,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
