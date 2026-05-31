import 'package:b2b_backend/models/auth_context.dart';
import 'package:dart_frog/dart_frog.dart';
import 'package:b2b_backend/repositories/profileRepository.dart';

Future<Response> onRequest(RequestContext context) async {
  final repo = context.read<ProfileRepository>();
  final method = context.request.method;
  final auth = context.read<AuthContext>();
  final userId = auth.userId;

  switch (method) {
    case HttpMethod.post:
      try {
        final body = await context.request.json() as Map<String, dynamic>;
        await repo.createDeliveryProfile(
          id: userId,
          drivingLicenseNum: body['driving_license_num'] as String? ?? 'Unknown',
          carId: body['car_id'] as String? ?? 'Unknown',
          carType: body['car_type'] as String?,
          wilaya: body['wilaya'] as String?,
          carModel: body['car_model'] as String?,
        );
        return Response.json(
            statusCode: 201, body: {'message': 'Delivery profile created successfully'});
      } catch (e) {
        return Response.json(statusCode: 400, body: {'error': e.toString()});
      }

    case HttpMethod.put:
      try {
        final body = await context.request.json() as Map<String, dynamic>;
        await repo.updateDelivery(
          userId: userId,
          drivingLicenseNum: body['driving_license_num'] as String?,
          carModel: body['car_model'] as String?,
          carId: body['car_id'] as String?,
        );
        return Response.json(
            statusCode: 200, body: {'message': 'Delivery profile updated successfully'});
      } catch (e) {
        return Response.json(statusCode: 400, body: {'error': e.toString()});
      }

    default:
      return Response.json(
          statusCode: 405, body: {'error': 'Method not allowed'});
  }
}
