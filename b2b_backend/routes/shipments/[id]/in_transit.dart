import 'package:dart_frog/dart_frog.dart';
import 'package:b2b_backend/repositories/shipmentRepository.dart';

// POST /shipments/:id/in_transit — driver is on the road with this package
Future<Response> onRequest(RequestContext context, String id) async {
  final repo = context.read<ShipmentRepository>();

  if (context.request.method != HttpMethod.post) {
    return Response(statusCode: 405);
  }

  try {
    await repo.markAsInTransit(shipmentId: id);
    return Response.json(body: {'message': 'Shipment marked as in transit'});
  } catch (e) {
    return Response.json(statusCode: 500, body: {'error': e.toString()});
  }
}
