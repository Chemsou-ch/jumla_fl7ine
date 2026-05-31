import 'dart:io';
import 'package:dart_frog/dart_frog.dart';
import 'package:b2b_backend/repositories/orderRepository.dart';

// GET /order/total?date= — daily confirmed order count for the wholesaler
Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.get) {
    return Response(statusCode: HttpStatus.methodNotAllowed);
  }

  final repo = context.read<OrderRepository>();
  final userId = context.read<String>();
  final queryParams = context.request.url.queryParameters;

  try {
    DateTime date;
    final dateStr = queryParams['date'];
    
    if (dateStr != null) {
      date = DateTime.parse(dateStr);
    } else {
      date = DateTime.now();
    }

    final total = await repo.numberOfDailyOrders(
      wholesalerId: userId,
      date: date,
    );

    return Response.json(
      body: {
        'total': total,
        'date': date.toIso8601String().split('T')[0],
      },
    );
  } catch (e) {
    return Response.json(
      statusCode: HttpStatus.internalServerError,
      body: {'error': e.toString()},
    );
  }
}
