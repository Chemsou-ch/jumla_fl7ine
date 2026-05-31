import 'package:b2b_backend/repositories/orderRepository.dart';
import 'package:b2b_backend/repositories/profileRepository.dart';
import 'package:dart_frog/dart_frog.dart';

Future<Response> onRequest(RequestContext context) async {
  final method = context.request.method;
  final userId = context.read<String>();
  final orderRepo = context.read<OrderRepository>();
  final profileRepo = context.read<ProfileRepository>();

  if (method != HttpMethod.get) {
    return Response.json(statusCode: 405, body: {'error': 'Method not allowed'});
  }

  try {
    final role = await profileRepo.userRole(userId);
    
    if (role == 'wholesaler') {
      final totalOrders = await orderRepo.numberOfOrders(wholesaler_id: userId);
      final totalEarnings = await orderRepo.calculateTotalEarnings(wholesalerId: userId);
      return Response.json(body: {
        'totalOrders': totalOrders,
        'totalEarnings': totalEarnings,
      });
    } else if (role == 'retailer') {
      final totalOrders = await orderRepo.numberOfRetailerOrders(retailer_id: userId);
      final totalSpend = await orderRepo.calculateTotalSpend(retailerId: userId);
      return Response.json(body: {
        'totalOrders': totalOrders,
        'totalSpend': totalSpend,
      });
    }

    return Response.json(statusCode: 400, body: {'error': 'Unsupported role for order stats'});
  } catch (e) {
    return Response.json(statusCode: 500, body: {'error': e.toString()});
  }
}
