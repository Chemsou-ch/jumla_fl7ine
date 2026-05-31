import 'package:dart_frog/dart_frog.dart';
import 'package:b2b_backend/repositories/shipmentRepository.dart';
import 'package:b2b_backend/models/auth_context.dart';

Future<Response> onRequest(RequestContext context) async {
  final repo = context.read<ShipmentRepository>();
  final auth = context.read<AuthContext>();

  if (context.request.method != HttpMethod.get) {
    return Response(statusCode: 405);
  }

  try {
    final history = await repo.getCompletedShipmentsForDriver(
      driverId: auth.userId,
    );
    return Response.json(body: history);
  } catch (e) {
    return Response.json(statusCode: 500, body: {'error': e.toString()});
  }
}
