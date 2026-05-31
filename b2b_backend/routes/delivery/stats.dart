import 'package:dart_frog/dart_frog.dart';
import 'package:b2b_backend/repositories/shipmentRepository.dart';
import 'package:b2b_backend/models/auth_context.dart';

// GET /delivery/stats — today's earnings for the current driver
Future<Response> onRequest(RequestContext context) async {
  final method = context.request.method;
  final auth = context.read<AuthContext>();
  final shipmentRepo = context.read<ShipmentRepository>();

  if (method != HttpMethod.get) {
    return Response.json(
        statusCode: 405, body: {'error': 'Method not allowed'});
  }

  try {
    final todayEarnings =
        await shipmentRepo.getTodayEarningsForDriver(auth.userId);
    final totalEarnings =
        await shipmentRepo.getTotalEarningsForDriver(auth.userId);
    final totalShipments =
        await shipmentRepo.numberOfShipmentsForDriver(auth.userId);

    return Response.json(body: {
      'todayEarnings': todayEarnings,
      'totalEarnings': totalEarnings,
      'totalShipments': totalShipments,
    });
  } catch (e) {
    return Response.json(statusCode: 500, body: {'error': e.toString()});
  }
}
