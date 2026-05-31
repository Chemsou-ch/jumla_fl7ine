import 'package:dart_frog/dart_frog.dart';
import 'package:b2b_backend/repositories/orderRepository.dart';

// moves order to processing; also creates the shipment row if delivery_price is provided
Future<Response> onRequest(RequestContext context, String id) async {
  final repo = context.read<OrderRepository>();

  if (context.request.method != HttpMethod.post) {
    return Response(statusCode: 405);
  }

  try {
    double? deliveryPrice;
    try {
      final body = await context.request.json() as Map<String, dynamic>;
      if (body['delivery_price'] != null) {
        deliveryPrice = (body['delivery_price'] as num).toDouble();
      }
    } catch (_) {
    }

    await repo.checkoutOrder(orderId: id, deliveryPrice: deliveryPrice);
    return Response.json(body: {'message': 'Order checked out successfully'});
  } catch (e) {
    return Response.json(statusCode: 500, body: {'error': e.toString()});
  }
}
