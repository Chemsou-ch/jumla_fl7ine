import 'package:dart_frog/dart_frog.dart';
import 'package:b2b_backend/repositories/orderRepository.dart';

/// Updates or deletes a specific item within a user's cart/order.
Future<Response> onRequest(RequestContext context, String id, String itemId) async {
  final repo = context.read<OrderRepository>();
  final method = context.request.method;

  switch (method) {
    case HttpMethod.patch:
      try {
        final body = await context.request.json() as Map<String, dynamic>;
        final newQuantity = body['quantity'] as int?;
        final unitPrice = body['unit_price'] != null ? (body['unit_price'] as num).toDouble() : null;

        if (newQuantity == null || unitPrice == null) {
          return Response.json(
            statusCode: 400,
            body: {'error': 'Quantity and unit price are required for update'},
          );
        }

        final updatedItem = await repo.updateOrderItemQuantity(
          itemId: itemId,
          orderId: id,
          newQuantity: newQuantity,
          unitPrice: unitPrice,
        );

        return Response.json(body: updatedItem.toJson());
      } catch (e) {
        return Response.json(statusCode: 400, body: {'error': e.toString()});
      }

    case HttpMethod.delete:
      try {
        await repo.deleteOrderItem(itemId: itemId, orderId: id);
        return Response.json(body: {'message': 'Item removed from order'});
      } catch (e) {
        return Response.json(statusCode: 500, body: {'error': e.toString()});
      }

    default:
      return Response(statusCode: 405);
  }
}
