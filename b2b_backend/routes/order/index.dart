import 'dart:math';
import 'package:dart_frog/dart_frog.dart';
import 'package:uuid/uuid.dart';
import 'package:b2b_backend/repositories/orderRepository.dart';
import 'package:b2b_backend/repositories/profileRepository.dart';
import 'package:shared_models/src/order.dart';

Future<Response> onRequest(RequestContext context) async {
  final repo = context.read<OrderRepository>();
  final method = context.request.method;
  final userId = context.read<String>();

  switch (method) {
    case HttpMethod.get:
      try {
        final profileRepo = context.read<ProfileRepository>();
        final role = await profileRepo.userRole(userId);

        List<Order> orders;
        if (role == 'wholesaler') {
          orders = await repo.fetchWholesalerOrders(userId);
        } else {
          orders = await repo.fetchOrders(userId);
        }

        return Response.json(body: orders.map((o) => o.toJson()).toList());
      } catch (e) {
        return Response.json(statusCode: 500, body: {'error': e.toString()});
      }

    case HttpMethod.put:
      try {
        final body = await context.request.json() as Map<String, dynamic>;
        final wholesalerId = body['wholesaler_id'] as String?;
        if (wholesalerId == null) {
          return Response.json(
            statusCode: 400,
            body: {'error': 'wholesaler_id is required'},
          );
        }

        final id = const Uuid().v4();
        final orderCode = (100000 + Random().nextInt(900000)).toString();

        final cart = await repo.createOrder(
          id: id,
          retailerId: userId,
          wholesalerId: wholesalerId,
          orderCode: orderCode,
        );
        return Response.json(statusCode: 201, body: cart.toJson());
      } catch (e) {
        return Response.json(statusCode: 500, body: {'error': e.toString()});
      }

    case HttpMethod.delete:
      try {
        final queryParams = context.request.url.queryParameters;
        final id = queryParams['id'];
        if (id == null) {
          return Response.json(
            statusCode: 400,
            body: {'error': 'Order ID is required for deletion'},
          );
        }

        await repo.deleteOrder(id);
        return Response.json(body: {'message': 'Order deleted successfully'});
      } catch (e) {
        return Response.json(statusCode: 500, body: {'error': e.toString()});
      }

    default:
      return Response(statusCode: 405);
  }
}
