import 'package:b2b_backend/middleware/auth_middleware.dart';
import 'package:dart_frog/dart_frog.dart';

/// Secures the admin routes by requiring a valid authentication token.
Handler middleware(Handler handler) {
  return handler.use(authMiddleware());
}
