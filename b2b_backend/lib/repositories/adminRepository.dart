import 'package:supabase/supabase.dart';
import 'package:shared_models/src/enums.dart';

class AdminRepository {
  const AdminRepository(this._supabase);

  final SupabaseClient _supabase;

  // builds a UTC day range [00:00, 00:00+1d] for date-scoped queries
  ({String start, String end}) _buildDayRange(DateTime date) {
    final start = DateTime(
      date.year,
      date.month,
      date.day,
    ).toUtc();

    final end = start.add(const Duration(days: 1));

    return (
      start: start.toIso8601String(),
      end: end.toIso8601String(),
    );
  }

  Never _handleError(String method, Object error) {
    throw Exception('$method failed: $error');
  }

  // TODO: replace with actual revenue from orders once billing is wired up
  Future<double> getMonthlyRevenue() async {
    try {
      final activeUsers = await getTotalActiveUsers();
      return activeUsers * 4000.0;
    } catch (e) {
      _handleError('getMonthlyRevenue', e);
    }
  }

  // counts all rows in profiles — includes every role
  Future<int> getTotalActiveUsers() async {
    try {
      final res = await _supabase
          .from('profiles')
          .select('id')
          .count(CountOption.exact);

      return res.count;
    } catch (e) {
      _handleError('getTotalActiveUsers', e);
    }
  }

  // all-time delivered shipments count
  Future<int> getCompletedDeliveries() async {
    try {
      final res = await _supabase
          .from('shipments')
          .select('id')
          .eq(
            'status',
            ShipmentStatus.delivered.toDbString(),
          )
          .count(CountOption.exact);

      return res.count;
    } catch (e) {
      _handleError('getCompletedDeliveries', e);
    }
  }

  // groups sign-ups by month and year to track growth trends
  Future<Map<String, dynamic>> getPlatformGrowth() async {
    try {
      final data = await _supabase.from('profiles').select('created_at').order(
            'created_at',
            ascending: true,
          );

      final rows = List<Map<String, dynamic>>.from(data);

      final Map<String, int> monthlyGrowth = {};
      final Map<String, int> yearlyGrowth = {};

      for (final item in rows) {
        final createdAt = item['created_at'];

        if (createdAt == null) continue;

        final date = DateTime.tryParse(
          createdAt.toString(),
        );

        if (date == null) continue;

        final monthKey =
            '${date.year}-${date.month.toString().padLeft(2, '0')}';

        final yearKey = '${date.year}';

        monthlyGrowth[monthKey] = (monthlyGrowth[monthKey] ?? 0) + 1;

        yearlyGrowth[yearKey] = (yearlyGrowth[yearKey] ?? 0) + 1;
      }

      return {
        'monthly': monthlyGrowth,
        'yearly': yearlyGrowth,
      };
    } catch (e) {
      _handleError('getPlatformGrowth', e);
    }
  }

  // recent sign-ups used as a proxy for activity feed — swap for an audit log later
  Future<List<Map<String, dynamic>>> getRecentActivity({
    int limit = 10,
  }) async {
    try {
      final data = await _supabase
          .from('profiles')
          .select()
          .order(
            'created_at',
            ascending: false,
          )
          .limit(limit);

      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      _handleError('getRecentActivity', e);
    }
  }

  // orders that are still in-flight: pending, processing, or shipped
  Future<int> getActiveOrdersCount({
    DateTime? date,
  }) async {
    try {
      final statuses = [
        OrderStatus.pending.name,
        OrderStatus.processing.name,
        OrderStatus.shipped.name,
      ];

      var query =
          _supabase.from('orders').select('id').inFilter('status', statuses);

      if (date != null) {
        final range = _buildDayRange(date);

        query =
            query.gte('created_at', range.start).lt('created_at', range.end);
      }

      final res = await query.count(CountOption.exact);

      return res.count;
    } catch (e) {
      _handleError('getActiveOrdersCount', e);
    }
  }

  // orders sitting at pending — waiting on wholesaler confirmation
  Future<int> getPendingApprovalCount({
    DateTime? date,
  }) async {
    try {
      var query = _supabase.from('orders').select('id').eq(
            'status',
            OrderStatus.pending.name,
          );

      if (date != null) {
        final range = _buildDayRange(date);

        query =
            query.gte('created_at', range.start).lt('created_at', range.end);
      }

      final res = await query.count(CountOption.exact);

      return res.count;
    } catch (e) {
      _handleError('getPendingApprovalCount', e);
    }
  }

  // shipments currently on the road
  Future<int> getInTransitCount({
    DateTime? date,
  }) async {
    try {
      var query = _supabase.from('shipments').select('id').eq(
            'status',
            ShipmentStatus.inTransit.toDbString(),
          );

      if (date != null) {
        final range = _buildDayRange(date);

        query =
            query.gte('created_at', range.start).lt('created_at', range.end);
      }

      final res = await query.count(CountOption.exact);

      return res.count;
    } catch (e) {
      _handleError('getInTransitCount', e);
    }
  }

  // delivered shipments for a given day (defaults to today)
  Future<int> getDeliveredTodayCount({
    DateTime? date,
  }) async {
    try {
      final targetDate = date ?? DateTime.now();

      final range = _buildDayRange(targetDate);

      final res = await _supabase
          .from('shipments')
          .select('id')
          .eq(
            'status',
            ShipmentStatus.delivered.toDbString(),
          )
          .gte('created_at', range.start)
          .lt('created_at', range.end)
          .count(CountOption.exact);

      return res.count;
    } catch (e) {
      _handleError('getDeliveredTodayCount', e);
    }
  }

  // joins wholesaler + retailer store names — limit bumped to 1000 when filtering by date
  Future<List<Map<String, dynamic>>> searchOrders({
    DateTime? date,
  }) async {
    var query = _supabase.from('orders').select('''
            order_code,
            total_price,
            status,
            created_at,

            wholesaler:businesses!orders_wholesaler_id_fkey(
              store_name
            ),

            retailer:businesses!orders_retailer_id_fkey(
              store_name
            )
            ''');

    if (date != null) {
      final range = _buildDayRange(date);

      query = query.gte('created_at', range.start).lt('created_at', range.end);
    }

    final data = await query
        .order(
          'created_at',
          ascending: false,
        )
        .limit(date != null ? 1000 : 20);

    final rows = List<Map<String, dynamic>>.from(data);

    return rows.map((row) {
      final wholesaler = row['wholesaler'] as Map<String, dynamic>?;

      final retailer = row['retailer'] as Map<String, dynamic>?;

      return {
        'order_code': row['order_code'],
        'total_price': row['total_price'],
        'status': row['status'],
        'created_at': row['created_at'],
        'wholesaler_name': wholesaler?['store_name'],
        'retailer_name': retailer?['store_name'],
      };
    }).toList();
  }
}
