import 'package:b2b_backend/middleware/auth_middleware.dart';
import 'package:dart_frog/dart_frog.dart';

/// Injects authentication context specifically for product endpoints.
Handler middleware(Handler handler) {
  return handler.use(authMiddleware());
}
