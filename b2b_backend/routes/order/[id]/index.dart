import 'package:dart_frog/dart_frog.dart';
import 'package:b2b_backend/repositories/orderRepository.dart';
import 'package:shared_models/src/enums.dart';

// PATCH updates order status, DELETE drops the order by id
Future<Response> onRequest(RequestContext context, String id) async {
  final method = context.request.method;
  final repo = context.read<OrderRepository>();

  switch (method) {
    case HttpMethod.patch:
      try {
        final body = await context.request.json() as Map<String, dynamic>;
        final statusStr = body['status'] as String?;
        if (statusStr == null) {
          return Response.json(
            statusCode: 400,
            body: {'error': 'status is required'},
          );
        }
        final status = OrderStatus.fromString(statusStr);
        await repo.updateOrderStatus(id, status);
        return Response.json(
          body: {'message': 'Order status updated to ${status.name}'},
        );
      } catch (e) {
        return Response.json(
          statusCode: 400,
          body: {'error': 'Failed to update order: ${e.toString()}'},
        );
      }

    case HttpMethod.delete:
      try {
        await repo.deleteOrder(id);
        return Response.json(
          statusCode: 200,
          body: {'message': 'Order deleted successfully'},
        );
      } catch (e) {
        return Response.json(
          statusCode: 400,
          body: {'error': 'Failed to delete order: ${e.toString()}'},
        );
      }

    default:
      return Response.json(
        statusCode: 405,
        body: {'error': 'Method not allowed'},
      );
  }
}
