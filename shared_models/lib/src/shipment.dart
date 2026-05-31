// lib/models/shipment.dart

import 'enums.dart';

class ProofOfDelivery {
  final String? signatureUrl;
  final String? photoUrl;
  final String? receivedBy;

  ProofOfDelivery({
    this.signatureUrl,
    this.photoUrl,
    this.receivedBy,
  });

  Map<String, dynamic> toJson() => {
        'signature_url': signatureUrl,
        'photo_url': photoUrl,
        'received_by': receivedBy,
      };
}

class Shipment {
  final String id;
  final String orderId;
  final String? deliverymanId;
  final String? trackingNumber;
  final DateTime? estimatedArrival;
  final DateTime? pickupTime;
  final DateTime? deliveryAt;
  final String? reciverdBy;
  final String? podSignatureUrl;
  final String? podPhotoUrl;
  final String? deliveryNotes;
  final ShipmentStatus status;
  final DateTime? createdAt;

  Shipment({
    required this.id,
    required this.orderId,
    this.deliverymanId,
    this.trackingNumber,
    this.estimatedArrival,
    this.pickupTime,
    this.deliveryAt,
    this.reciverdBy,
    this.podSignatureUrl,
    this.podPhotoUrl,
    this.deliveryNotes,
    required this.status,
    this.createdAt,
  });

  factory Shipment.fromJson(Map<String, dynamic> json) {
    return Shipment(
      id: json['id'] as String,
      orderId: json['order_id'] as String,
      deliverymanId: json['deliveryman_id'] as String?,
      trackingNumber: json['tracking_number'] as String?,
      estimatedArrival: json['estimated_arrival'] != null
          ? DateTime.parse(json['estimated_arrival'])
          : null,
      pickupTime: json['pickup_time'] != null
          ? DateTime.parse(json['pickup_time'])
          : null,
      status: ShipmentStatus.fromString(json['status'] as String),
      deliveryAt: json['delivery_at'] != null
          ? DateTime.parse(json['delivery_at'])
          : null,
      reciverdBy: json['reciverd_by'] as String?,
      podSignatureUrl: json['pod_signature_url'] as String?,
      podPhotoUrl: json['pod_photo_url'] as String?,
      deliveryNotes: json['delivery_notes'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'order_id': orderId,
        'deliveryman_id': deliverymanId,
        'tracking_number': trackingNumber,
        'estimated_arrival': estimatedArrival?.toIso8601String(),
        'pickup_time': pickupTime?.toIso8601String(),
        'delivery_at': deliveryAt?.toIso8601String(),
        'reciverd_by': reciverdBy,
        'pod_signature_url': podSignatureUrl,
        'pod_photo_url': podPhotoUrl,
        'delivery_notes': deliveryNotes,
        'status': status.toDbString(),
      };
}
