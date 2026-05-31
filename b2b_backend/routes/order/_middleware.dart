import 'package:dart_frog/dart_frog.dart';
import 'package:supabase/supabase.dart';

// validates token and injects user.id into context for all order routes
Handler middleware(Handler handler) {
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
      if (user == null) throw Exception('User not found');
      
      return handler(context.provide<String>(() => user.id));
    } catch (e) {
      return Response.json(
        statusCode: 401,
        body: {'error': 'Unauthorized: Token is expired or invalid.'},
      );
    }
  };
}
