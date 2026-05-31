import 'dart:io';
import 'package:dart_frog/dart_frog.dart';
import 'package:b2b_backend/repositories/orderRepository.dart';

// GET /order/revenue?date= — sums confirmed orders for the wholesaler, defaults to today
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

    final revenue = await repo.calculateDailyRevenue(
      wholesalerId: userId,
      date: date,
    );

    return Response.json(
      body: {
        'revenue': revenue,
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
