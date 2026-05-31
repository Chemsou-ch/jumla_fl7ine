import 'package:dart_frog/dart_frog.dart';
import 'package:b2b_backend/repositories/profileRepository.dart';

Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.post) {
    return Response(statusCode: 405, body: 'Method Not Allowed');
  }

  try {
    final body = await context.request.json() as Map<String, dynamic>;

    final email = body['email'] as String?;
    final password = body['password'] as String?;
    final fullName = body['full_name'] as String? ?? 'Unknown';
    final phoneNumber = body['phone_number'] as String? ?? 'Unknown';
    final avatarUrl = body['avatar_url'] as String?;

    final role = body['role'] as String?;

    if (email == null || password == null || role == null) {
      return Response.json(
          statusCode: 400,
          body: {'error': 'Email, password, and role are required.'});
    }

    final repo = context.read<ProfileRepository>();

    final userId = await repo.signUpUser(
      email: email,
      password: password,
      userMetadata: {'role': role},
    );

    if (userId == null) {
      return Response.json(
          statusCode: 500, body: {'error': "Sign up failed in Auth"});
    }

    await repo.createProfile(userId, fullName, phoneNumber, role, avatarUrl);

    return Response.json(statusCode: 201, body: {
      'message': 'Account created successfully',
      'user_id': userId,
      'role': role
    });
  } catch (e) {
    return Response.json(statusCode: 400, body: {'error': e.toString()});
  }
}
