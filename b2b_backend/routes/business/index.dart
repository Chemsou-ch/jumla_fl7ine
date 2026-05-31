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
        await repo.createBusiness(
          userId,
          body['store_name'] as String? ??
              body['storeName'] as String? ??
              'Unnamed Store',
          body['wilaya'] as String? ?? 'Unknown',
          body['category'] as String? ?? 'General',
          body['full_address'] as String? ?? body['fullAddress'] as String?,
          body['business_number'] as String? ??
              body['businessNumber'] as String?,
          body['image_url'] as String? ?? body['imageUrl'] as String?,
        );
        return Response.json(
            statusCode: 201,
            body: {'message': 'Business created successfully'});
      } catch (e) {
        return Response.json(statusCode: 400, body: {'error': e.toString()});
      }

    case HttpMethod.put:
      try {
        final body = await context.request.json() as Map<String, dynamic>;
        await repo.updateBusiness(
          userId: userId,
          storeName:
              body['store_name'] as String? ?? body['storeName'] as String?,
          wilaya: body['wilaya'] as String?,
          imageUrl: body['image_url'] as String? ?? body['imageUrl'] as String?,
          category: body['category'] as String?,
          fullAddress:
              body['full_address'] as String? ?? body['fullAddress'] as String?,
          businessNumber: body['business_number'] as String? ??
              body['businessNumber'] as String?,
        );
        return Response.json(
            statusCode: 200,
            body: {'message': 'Business updated successfully'});
      } catch (e) {
        return Response.json(statusCode: 400, body: {'error': e.toString()});
      }

    default:
      return Response.json(
          statusCode: 405, body: {'error': 'Method not allowed'});
  }
}
