import 'dart:math';
import 'package:dart_frog/dart_frog.dart';
import 'package:uuid/uuid.dart';
import 'package:b2b_backend/repositories/orderRepository.dart';
import 'package:shared_models/src/order.dart';
import 'package:shared_models/src/order_item.dart';
import 'package:shared_models/src/enums.dart';

// POST /order/cart — adds item to existing pending cart, or creates one if none exists
// blocks mixed-cart: can't add products from two different wholesalers
Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.post) {
    return Response.json(statusCode: 405, body: {'error': 'Method not allowed'});
  }

  try {
    final repo = context.read<OrderRepository>();
    final userId = context.read<String>();
    
    final body = await context.request.json() as Map<String, dynamic>;
    final productId = body['product_id'] as String;
    final wholesalerId = body['wholesaler_id'] as String;
    final productName = body['product_name'] as String;
    final quantity = body['quantity'] as int;
    final unitPrice = body['unit_price'] as num;

    final orders = await repo.fetchOrders(userId);
    Order? pendingOrder;
    try {
      pendingOrder = orders.firstWhere((o) => o.status == OrderStatus.pending);
    } catch (_) {
      pendingOrder = null;
    }

    String orderId;
    if (pendingOrder != null) {
      if (pendingOrder.wholesalerId != wholesalerId) {
        return Response.json(
          statusCode: 400,
          body: {
            'error': 'You already have an open cart for another wholesaler. Please process or clear it first.',
            'code': 'MIXED_CART',
          },
        );
      }
      orderId = pendingOrder.id;

      final items = await repo.fetchOrderItems(orderId);
      try {
        final existingItem = items.firstWhere((i) => i.productId == productId);
        final updated = await repo.updateOrderItemQuantity(
          itemId: existingItem.id,
          orderId: orderId,
          newQuantity: existingItem.quantity + quantity,
          unitPrice: unitPrice.toDouble(),
        );
        return Response.json(statusCode: 200, body: updated.toJson());
      } catch (_) {
      }
    } else {
      final id = const Uuid().v4();
      final orderCode = (100000 + Random().nextInt(900000)).toString();
      final newOrder = await repo.createOrder(
        id: id,
        retailerId: userId,
        wholesalerId: wholesalerId,
        orderCode: orderCode,
      );
      orderId = newOrder.id;
    }

    final String itemId = const Uuid().v4();
    final OrderItem newItem = await repo.addOrderItem(
       OrderItem(
          id: itemId,
          orderId: orderId,
          productId: productId,
          productName: productName,
          quantity: quantity,
          unitPrice: unitPrice.toDouble(),
          totalPrice: quantity * unitPrice.toDouble(),
       ),
    );

    return Response.json(statusCode: 201, body: newItem.toJson());
  } catch (e) {
    return Response.json(statusCode: 500, body: {'error': e.toString()});
  }
}
