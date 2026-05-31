import 'package:dart_frog/dart_frog.dart';
import 'package:b2b_backend/repositories/adminRepository.dart';

Future<Response> onRequest(RequestContext context) async {
  final method = context.request.method;

  if (method != HttpMethod.get) {
    return Response.json(
        statusCode: 405, body: {'error': 'Method not allowed'});
  }

  try {
    final adminRepo = context.read<AdminRepository>();

    final results = await Future.wait([
      adminRepo.getMonthlyRevenue(),
      adminRepo.getTotalActiveUsers(),
      adminRepo.getCompletedDeliveries(),
      adminRepo.getPlatformGrowth(),
      adminRepo.getRecentActivity(),
      adminRepo.getActiveOrdersCount(),
      adminRepo.getPendingApprovalCount(),
      adminRepo.getInTransitCount(),
      adminRepo.getDeliveredTodayCount(),
    ]);

    return Response.json(
      statusCode: 200,
      body: {
        'monthlyRevenue': results[0],
        'totalActiveUsers': results[1],
        'completedDeliveries': results[2],
        'platformGrowth': results[3],
        'recentActivity': results[4],
        'activeOrders': results[5],
        'pendingApproval': results[6],
        'inTransit': results[7],
        'deliveredToday': results[8],
      },
    );
  } catch (e) {
    return Response.json(statusCode: 500, body: {'error': e.toString()});
  }
}
