// lib/models/profile.dart

import 'enums.dart';

class Profile {
  final String id;
  final String fullName;
  final String? phoneNumber;
  final String? avatarUrl;
  final UserRole role;
  final DateTime? createdAt;
  final double rating;
  final int ratingCount;

  Profile({
    required this.id,
    required this.fullName,
    this.phoneNumber,
    this.avatarUrl,
    required this.role,
    this.createdAt,
    this.rating = 0.0,
    this.ratingCount = 0,
  });

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      id: json['id'] as String,
      fullName: json['full_name'] as String,
      phoneNumber: json['phone_number'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      role: UserRole.fromString(json['role'] as String),
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : null,
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      ratingCount: json['rating_count'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'full_name': fullName,
    'phone_number': phoneNumber,
    'avatar_url': avatarUrl,
    'role': role.name,
    'rating': rating,
    'rating_count': ratingCount,
  };
  Profile copyWith({
    String? id,
    String? fullName,
    String? phoneNumber,
    String? avatarUrl,
    UserRole? role,
    DateTime? createdAt,
    double? rating,
    int? ratingCount,
  }) {
    return Profile(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
      rating: rating ?? this.rating,
      ratingCount: ratingCount ?? this.ratingCount,
    );
  }
}
