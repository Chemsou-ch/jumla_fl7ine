import 'package:b2b_backend/models/auth_context.dart';
import 'package:dart_frog/dart_frog.dart';
import 'package:supabase/supabase.dart';

Middleware authMiddleware() {
  return (handler) {
    return (context) async {
      final supabase = context.read<SupabaseClient>();
      final authHeader = context.request.headers['Authorization'];

      if (authHeader == null || !authHeader.startsWith('Bearer ')) {
        return Response.json(
          statusCode: 401,
          body: {'error': 'Unauthorized: Missing or invalid token.'},
        );
      }

      final token = authHeader.substring(7);

      try {
        final response = await supabase.auth.getUser(token);
        final user = response.user;

        if (user == null) {
          return Response.json(
            statusCode: 401,
            body: {'error': 'Unauthorized: User not found.'},
          );
        }

        final authContext = AuthContext(
          userId: user.id,
          email: user.email,
          token: token,
        );

        return handler(context.provide<AuthContext>(() => authContext));
      } catch (e) {
        return Response.json(
          statusCode: 401,
          body: {'error': 'Unauthorized: Token is expired or invalid.'},
        );
      }
    };
  };
}
