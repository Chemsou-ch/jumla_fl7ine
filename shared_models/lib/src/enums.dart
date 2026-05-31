// lib/models/enums.dart

enum UserRole {
  wholesaler,
  retailer,
  deliveryman;

  static UserRole fromString(String role) {
    return UserRole.values.firstWhere(
      (e) => e.name == role,
      orElse: () => UserRole.retailer,
    );
  }
}

enum OrderStatus {
  pending,
  processing,
  shipped,
  delivered,
  cancelled;

  static OrderStatus fromString(String status) {
    return OrderStatus.values.firstWhere(
      (e) => e.name == status,
      orElse: () => OrderStatus.pending,
    );
  }
}

enum ShipmentStatus {
  pending,
  assigned,
  pickedUp,
  inTransit,
  delivered,
  failedAttempt;

  static ShipmentStatus fromString(String status) {
    if (status == 'in_transit') return ShipmentStatus.inTransit;
    if (status == 'picked_up') return ShipmentStatus.pickedUp;
    if (status == 'failed_attempt' || status == 'failed') {
      return ShipmentStatus.failedAttempt;
    }
    return ShipmentStatus.values.firstWhere(
      (e) => e.name == status,
      orElse: () => ShipmentStatus.pending,
    );
  }

  String toDbString() {
    if (this == ShipmentStatus.inTransit) return 'in_transit';
    if (this == ShipmentStatus.pickedUp) return 'picked_up';
    if (this == ShipmentStatus.failedAttempt) return 'failed_attempt';
    return name;
  }
}
