import 'package:b2b_backend/middleware/auth_middleware.dart';
import 'package:dart_frog/dart_frog.dart';

/// Applies global authentication middleware for profile endpoints.
Handler middleware(Handler handler) {
  return handler.use(authMiddleware());
}
