import 'package:b2b_backend/models/auth_context.dart';
import 'package:dart_frog/dart_frog.dart';
import 'package:b2b_backend/repositories/profileRepository.dart';

Future<Response> onRequest(RequestContext context) async {
  final repo = context.read<ProfileRepository>();
  final method = context.request.method;
  final auth = context.read<AuthContext>();
  final userId = auth.userId;

  switch (method) {
    case HttpMethod.get:
      try {
        final role = await repo.userRole(userId);

        if (role == 'wholesaler' || role == 'retailer') {
          final profile = await repo.fetchProfileDetail(userId: userId);
          if (profile == null) {
            return Response.json(
                statusCode: 404, body: {'error': 'Profile not found'});
          }
          final detailed = await repo.fetchWholesalerDetail(userId: userId);

          final info = {...profile, ...?detailed};
          return Response.json(statusCode: 200, body: info);
        } else if (role == 'delivery' || role == 'deliveryman') {
          final profile = await repo.fetchProfileDetail(userId: userId);
          if (profile == null) {
            return Response.json(
                statusCode: 404, body: {'error': 'Profile not found'});
          }
          final detailed = await repo.fetchDeliveryDetail(userId: userId);

          final info = {...profile, ...?detailed};
          return Response.json(statusCode: 200, body: info);
        }

        final profile = await repo.fetchProfileDetail(userId: userId);
        if (profile == null) {
          return Response.json(
              statusCode: 404, body: {'error': 'Profile not found'});
        }
        return Response.json(statusCode: 200, body: profile);
      } catch (e) {
        return Response.json(statusCode: 500, body: {'error': e.toString()});
      }

    case HttpMethod.put:
      try {
        final body = await context.request.json() as Map<String, dynamic>;
        await repo.updateProfile(
          userId: userId,
          fullName: body['full_name'] as String? ?? body['fullName'] as String?,
          phoneNumber: body['phone_number'] as String? ?? body['phoneNumber'] as String?,
          avatarUrl: body['avatar_url'] as String? ?? body['avatarUrl'] as String?,
        );

        return Response.json(
            statusCode: 200, body: {'message': 'Profile updated successfully'});
      } catch (e) {
        return Response.json(statusCode: 400, body: {'error': e.toString()});
      }

    case HttpMethod.delete:
      try {
        await repo.deleteAccount(userId: userId);
        return Response.json(
            statusCode: 200, body: {'message': 'Account successfully deleted'});
      } catch (e) {
        return Response.json(statusCode: 500, body: {'error': e.toString()});
      }

    default:
      return Response.json(
          statusCode: 405, body: {'error': 'Method not allowed'});
  }
}
