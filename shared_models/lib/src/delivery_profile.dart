// lib/models/delivery_profile.dart

class DeliveryProfile {
  final String id;
  final String drivingLicenseNum;
  final String? carModel;
  final String carId;
  final DateTime? createdAt;

  DeliveryProfile({
    required this.id,
    required this.drivingLicenseNum,
    required this.carId,
    this.carModel,
    this.createdAt,
  });

  factory DeliveryProfile.fromJson(Map<String, dynamic> json) {
    return DeliveryProfile(
      id: json['id'] as String,
      drivingLicenseNum: json['driving_license_num'] as String,
      carModel: json['car_model'] as String?,
      carId: json['car_id'] as String,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'driving_license_num': drivingLicenseNum,
        'car_model': carModel,
        'car_id': carId,
      };
}
