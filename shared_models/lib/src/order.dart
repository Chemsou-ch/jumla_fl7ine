// lib/models/order.dart

import 'enums.dart';

class Order {
  final String id;
  final String? retailerId;
  final String? wholesalerId;
  final String? deliverymanId;
  final String orderCode;
  final double totalPrice;
  final double? deliveryPrice;
  final OrderStatus status;
  final DateTime? createdAt;
  final bool retailerRatedWholesaler;
  final bool retailerRatedDeliveryman;
  final bool wholesalerRatedRetailer;
  final bool wholesalerRatedDeliveryman;
  final bool deliverymanRatedRetailer;
  final bool deliverymanRatedWholesaler;

  Order({
    required this.id,
    this.retailerId,
    this.wholesalerId,
    this.deliverymanId,
    required this.orderCode,
    required this.totalPrice,
    this.deliveryPrice,
    required this.status,
    this.createdAt,
    this.retailerRatedWholesaler = false,
    this.retailerRatedDeliveryman = false,
    this.wholesalerRatedRetailer = false,
    this.wholesalerRatedDeliveryman = false,
    this.deliverymanRatedRetailer = false,
    this.deliverymanRatedWholesaler = false,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: json['id'] as String,
      retailerId: json['retailer_id'] as String?,
      wholesalerId: json['wholesaler_id'] as String?,
      deliverymanId: json['deliveryman_id'] as String?,
      orderCode: json['order_code'] as String,
      totalPrice: (json['total_price'] as num?)?.toDouble() ?? 0.0,
      deliveryPrice: (json['delivery_price'] as num?)?.toDouble(),
      status: OrderStatus.fromString(json['status'] as String),
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : null,
      retailerRatedWholesaler: json['retailer_rated_wholesaler'] as bool? ?? false,
      retailerRatedDeliveryman: json['retailer_rated_deliveryman'] as bool? ?? false,
      wholesalerRatedRetailer: json['wholesaler_rated_retailer'] as bool? ?? false,
      wholesalerRatedDeliveryman: json['wholesaler_rated_deliveryman'] as bool? ?? false,
      deliverymanRatedRetailer: json['deliveryman_rated_retailer'] as bool? ?? false,
      deliverymanRatedWholesaler: json['deliveryman_rated_wholesaler'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'retailer_id': retailerId,
    'wholesaler_id': wholesalerId,
    'deliveryman_id': deliverymanId,
    'order_code': orderCode,
    'total_price': totalPrice,
    'delivery_price': deliveryPrice,
    'status': status.name,
    'retailer_rated_wholesaler': retailerRatedWholesaler,
    'retailer_rated_deliveryman': retailerRatedDeliveryman,
    'wholesaler_rated_retailer': wholesalerRatedRetailer,
    'wholesaler_rated_deliveryman': wholesalerRatedDeliveryman,
    'deliveryman_rated_retailer': deliverymanRatedRetailer,
    'deliveryman_rated_wholesaler': deliverymanRatedWholesaler,
  };
}
