import 'package:b2b_backend/middleware/auth_middleware.dart';
import 'package:dart_frog/dart_frog.dart';

/// Injects authentication context into the request for business routes.
Handler middleware(Handler handler) {
  return handler.use(authMiddleware());
}
