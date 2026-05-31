import 'package:dart_frog/dart_frog.dart';
import 'package:uuid/uuid.dart';
import 'package:shared_models/src/order_item.dart';
import 'package:b2b_backend/repositories/orderRepository.dart';

/// Retrieves all items in a specific order or adds a new item to it.
Future<Response> onRequest(RequestContext context, String id) async {
  final method = context.request.method;
  final repo = context.read<OrderRepository>();

  switch (method) {
    case HttpMethod.get:
      try {
        final items = await repo.fetchOrderItems(id);

        return Response.json(
          statusCode: 200,
          body: items.map((OrderItem item) => item.toJson()).toList(),
        );
      } catch (e) {
        return Response.json(
          statusCode: 400,
          body: {'error': 'Failed to fetch cart items: ${e.toString()}'},
        );
      }

    case HttpMethod.post:
      try {
        final body = await context.request.json() as Map<String, dynamic>;

        final productId = body['product_id'] as String?;
        final productName = body['product_name'] as String?;
        final quantity = body['quantity'] as int?;
        final unitPrice = body['unit_price'] as num?;

        if (productId == null ||
            productName == null ||
            quantity == null ||
            unitPrice == null) {
          return Response.json(
            statusCode: 400,
            body: {
              'error':
                  'Missing required fields: product_id, product_name, quantity, unit_price'
            },
          );
        }

        if (quantity <= 0) {
          return Response.json(
            statusCode: 400,
            body: {'error': 'Quantity must be greater than 0'},
          );
        }

        final itemId = const Uuid().v4();
        final totalPrice = quantity * unitPrice.toDouble();

        final newItem = await repo.addOrderItem(
          OrderItem(
            id: itemId,
            orderId: id,
            productId: productId,
            productName: productName,
            quantity: quantity,
            unitPrice: unitPrice.toDouble(),
            totalPrice: totalPrice,
          ),
        );

        return Response.json(
          statusCode: 201,
          body: newItem.toJson(),
        );
      } catch (e) {
        return Response.json(
          statusCode: 400,
          body: {'error': 'Failed to add item to cart: ${e.toString()}'},
        );
      }

    default:
      return Response.json(
        statusCode: 405,
        body: {'error': 'Method not allowed'},
      );
  }
}
