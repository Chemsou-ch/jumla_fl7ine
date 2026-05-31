import 'dart:io';
import 'package:b2b_backend/models/auth_context.dart';
import 'package:dart_frog/dart_frog.dart';
import 'package:b2b_backend/repositories/productRepository.dart';

// GET /product/total — just the count, used for the dashboard stat card
Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.get) {
    return Response(statusCode: HttpStatus.methodNotAllowed);
  }

  final repo = context.read<ProductRepository>();
  final auth = context.read<AuthContext>();
  final wholesalerId = auth.userId;

  try {
    final total = await repo.showTotalProduct(wholesalerid: wholesalerId);
    return Response.json(body: {'total': total});
  } catch (e) {
    return Response.json(
      statusCode: HttpStatus.internalServerError,
      body: {'error': e.toString()},
    );
  }
}
