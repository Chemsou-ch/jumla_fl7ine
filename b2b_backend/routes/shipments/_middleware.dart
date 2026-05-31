import 'package:b2b_backend/middleware/auth_middleware.dart';
import 'package:dart_frog/dart_frog.dart';

/// Enforces authentication for all shipment related routes.
Handler middleware(Handler handler) {
  return handler.use(authMiddleware());
}
