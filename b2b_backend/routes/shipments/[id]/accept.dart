import 'package:dart_frog/dart_frog.dart';
import 'package:b2b_backend/repositories/shipmentRepository.dart';
import 'package:b2b_backend/models/auth_context.dart';

// POST /shipments/:id/accept — driver claims the job; returns 400 if already taken
Future<Response> onRequest(RequestContext context, String id) async {
  final repo = context.read<ShipmentRepository>();
  final auth = context.read<AuthContext>();

  if (context.request.method != HttpMethod.post) {
    return Response(statusCode: 405);
  }

  try {
    final success = await repo.acceptJob(
      shipmentId: id,
      driverId: auth.userId,
    );

    if (success) {
      return Response.json(body: {'message': 'Job accepted successfully'});
    } else {
      return Response.json(
          statusCode: 400,
          body: {'error': 'Failed to accept job or job is no longer available'});
    }
  } catch (e) {
    return Response.json(statusCode: 500, body: {'error': e.toString()});
  }
}
