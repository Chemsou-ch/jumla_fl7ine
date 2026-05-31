import 'package:dart_frog/dart_frog.dart';
import 'package:b2b_backend/repositories/adminRepository.dart';

Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.get) {
    return Response.json(
      statusCode: 405,
      body: {'error': 'Method not allowed'},
    );
  }

  try {
    final adminRepo = context.read<AdminRepository>();

    final params = context.request.uri.queryParameters;
    DateTime? date;
    if (params.containsKey('date')) {
      date = DateTime.tryParse(params['date']!);
      if (date == null) {
        return Response.json(
          statusCode: 400,
          body: {
            'error':
                'Invalid date format. Use ISO 8601 (e.g. "2024-05-05").',
          },
        );
      }
    }

    final orders = await adminRepo.searchOrders(date: date);

    return Response.json(
      statusCode: 200,
      body: {'orders': orders},
    );
  } catch (e) {
    return Response.json(
      statusCode: 500,
      body: {'error': e.toString()},
    );
  }
}
