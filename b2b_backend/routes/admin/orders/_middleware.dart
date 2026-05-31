import 'package:b2b_backend/middleware/auth_middleware.dart';
import 'package:dart_frog/dart_frog.dart';

/// Applies global authentication middleware for the admin orders sub-routes.
Handler middleware(Handler handler) {
  return handler.use(authMiddleware());
}
