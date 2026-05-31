import 'package:b2b_backend/middleware/auth_middleware.dart';
import 'package:dart_frog/dart_frog.dart';

/// Applies global auth middleware specifically for delivery-related endpoints.
Handler middleware(Handler handler) {
  return handler.use(authMiddleware());
}
