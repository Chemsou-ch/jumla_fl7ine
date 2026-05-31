import 'package:dart_frog/dart_frog.dart';
import 'package:supabase/supabase.dart';

// bypass auth for signUp — everything else needs a valid token
Handler middleware(Handler handler) {
  return (context) async {
    if (context.request.url.path == 'auth/signUp' ||
        context.request.url.path == 'signUp') {
      return handler(context);
    }
    return _requireAuth(handler)(context);
  };
}

// validates the bearer token — rejects with 401 if missing or expired
Middleware get _requireAuth {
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
        if (response.user == null) throw Exception('User not found');

        return handler(context);
      } catch (e) {
        return Response.json(
          statusCode: 401,
          body: {'error': 'Unauthorized: Token is expired or invalid.'},
        );
      }
    };
  };
}
