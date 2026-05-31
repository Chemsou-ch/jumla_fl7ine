import 'package:b2b_backend/models/auth_context.dart';
import 'package:dart_frog/dart_frog.dart';
import 'package:b2b_backend/repositories/productRepository.dart';
import 'package:uuid/uuid.dart';

Future<Response> onRequest(RequestContext context) async {
  final repo = context.read<ProductRepository>();
  final method = context.request.method;

  final auth = context.read<AuthContext>();
  final wholesalerId = auth.userId;

  switch (method) {
    case HttpMethod.post:
      try {
        final body = await context.request.json() as Map<String, dynamic>;
        final id = Uuid().v4();
        final name = body['name'] as String;
        final price = (body['price'] as num).toDouble();
        final quantity = body['quantity'] as int;
        final category = body['category'] as String?;
        final description = body['description'] as String?;
        final brand = body['brand'] as String?;
        final minimumOrder = body['minimumOrder'] as int?;
        final discount = (body['discount'] as num?)?.toDouble();
        final isAvailable = body['isAvailable'] as bool?;
        final businessId = body['business_id'] as String?;
        final imageUrl = body['image_url'] as String?;

        final res = await repo.createProduct(
          id: id,
          wholesalerId: wholesalerId,
          businessId: businessId,
          name: name,
          price: price,
          quantity: quantity,
          category: category,
          description: description,
          brand: brand,
          minimumOrder: minimumOrder,
          discount: discount,
          isAvailable: isAvailable,
          imageUrl: imageUrl,
        );

        return Response.json(statusCode: 201, body: res.toJson());
      } catch (e) {
        return Response.json(statusCode: 400, body: {'error': e.toString()});
      }

    case HttpMethod.get:
      try {
        final queryParams = context.request.uri.queryParameters;
        final page = int.tryParse(queryParams['page'] ?? '0') ?? 0;
        final pageSize = int.tryParse(queryParams['pageSize'] ?? '10') ?? 10;
        final keyword = queryParams['search'];
        final filter = queryParams['filter'];
        final filterAll = queryParams['all'] == 'true';

        List<dynamic> products;
        if (keyword != null && keyword.isNotEmpty) {
          products = await repo.search_for_product(
            page: page,
            pageSize: pageSize,
            keyword: keyword,
          );
        } else if (filter == 'high') {
          products = await repo.filterHighToLow(
            page: page,
            pageSize: pageSize,
            wholesaler_id: wholesalerId,
          );
        } else if (filter == 'low') {
          products = await repo.filterLowToHigh(
            page: page,
            pageSize: pageSize,
            wholesaler_id: wholesalerId,
          );
        } else if (filterAll) {
          products = await repo.fetchAllProducts(
            page: page,
            pageSize: pageSize,
          );
        } else {
          products = await repo.fetchProducts(
            page: page,
            pageSize: pageSize,
            wholesaler_id: wholesalerId,
          );
        }

        final productsJson =
            products.map((p) => (p as dynamic).toJson()).toList();
        return Response.json(statusCode: 200, body: productsJson);
      } catch (e) {
        return Response.json(statusCode: 500, body: {'error': e.toString()});
      }

    case HttpMethod.patch:
      try {
        final body = await context.request.json() as Map<String, dynamic>;
        final id = body['id'] as String?;
        if (id == null) {
          return Response.json(
            statusCode: 400,
            body: {'error': 'Product ID is required for update'},
          );
        }

        await repo.updateProduct(
          id: id,
          newName: body['name'] as String?,
          newCategory: body['category'] as String?,
          newDescription: body['description'] as String?,
          newBrand: body['brand'] as String?,
          newPrice:
              body['price'] != null ? (body['price'] as num).toDouble() : null,
          newQuantity: body['quantity'] as int?,
          newMinimumOrder: body['minimumOrder'] as int?,
          newDiscount: body['discount'] != null
              ? (body['discount'] as num).toDouble()
              : null,
          newIsAvailable: body['isAvailable'] as bool?,
          newImageUrl: body['image_url'] as String?,
        );

        return Response.json(body: {'message': 'Product updated successfully'});
      } catch (e) {
        return Response.json(statusCode: 400, body: {'error': e.toString()});
      }

    case HttpMethod.delete:
      try {
        final queryParams = context.request.url.queryParameters;
        final id = queryParams['id'];
        if (id == null) {
          return Response.json(
            statusCode: 400,
            body: {'error': 'Product ID is required for deletion'},
          );
        }

        await repo.deleteProduct(id);
        return Response.json(body: {'message': 'Product deleted successfully'});
      } catch (e) {
        return Response.json(statusCode: 500, body: {'error': e.toString()});
      }

    default:
      return Response.json(
          statusCode: 405, body: {'Error': 'Method not allowed!'});
  }
}
