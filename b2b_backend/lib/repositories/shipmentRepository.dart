import 'package:supabase/supabase.dart';
import 'package:shared_models/src/enums.dart';

class ShipmentRepository {
  const ShipmentRepository(this._supabase);
  final SupabaseClient _supabase;

  /// Assigns a specific delivery job to a driver if it is still pending.
  Future<bool> acceptJob({
    required String shipmentId,
    required String driverId,
  }) async {
    final existing = await _supabase
        .from('shipments')
        .select('id, status, deliveryman_id')
        .eq('id', shipmentId)
        .maybeSingle();

    print('[acceptJob] Shipment lookup for $shipmentId: $existing');

    if (existing == null) {
      print('[acceptJob] ERROR: Shipment not found');
      return false;
    }

    final currentStatus = existing['status'] as String?;
    final currentDriver = existing['deliveryman_id'];
    print(
        '[acceptJob] currentStatus=$currentStatus, currentDriver=$currentDriver, expectedStatus=${ShipmentStatus.pending.toDbString()}');

    if (currentStatus != ShipmentStatus.pending.toDbString()) {
      print(
          '[acceptJob] FAIL: Status mismatch — expected "pending", got "$currentStatus"');
      return false;
    }

    if (currentDriver != null) {
      print('[acceptJob] FAIL: Already assigned to driver $currentDriver');
      return false;
    }

    final response = await _supabase
        .from('shipments')
        .update({
          'deliveryman_id': driverId,
          'status': ShipmentStatus.assigned.toDbString(),
        })
        .eq('id', shipmentId)
        .eq('status', ShipmentStatus.pending.toDbString())
        .isFilter('deliveryman_id', null)
        .select();

    print('[acceptJob] Update result: $response');
    return response.isNotEmpty;
  }

  /// Fetches available pending shipments enriched with detailed location and cargo data.
  Future<List<Map<String, dynamic>>> getAvailableJobsWithDetails() async {
    final shipmentsData = await _supabase
        .from('shipments')
        .select()
        .eq('status', ShipmentStatus.pending.toDbString())
        .isFilter('deliveryman_id', null)
        .order('created_at', ascending: false);

    final List<Map<String, dynamic>> enrichedJobs = [];

    for (var s in shipmentsData as List<dynamic>) {
      final shipment = s as Map<String, dynamic>;
      final orderId = shipment['order_id'] as String;

      final orderData = await _supabase
          .from('orders')
          .select()
          .eq('id', orderId)
          .maybeSingle();

      if (orderData == null) continue;

      final wholesalerId = orderData['wholesaler_id'] as String?;
      final retailerId = orderData['retailer_id'] as String?;

      final pickupData = wholesalerId != null
          ? await _supabase
              .from('businesses')
              .select('wilaya, full_address')
              .eq('id', wholesalerId)
              .maybeSingle()
          : null;

      final dropoffData = retailerId != null
          ? await _supabase
              .from('businesses')
              .select('wilaya, full_address')
              .eq('id', retailerId)
              .maybeSingle()
          : null;

      final itemsData = await _supabase
          .from('order_items')
          .select('id')
          .eq('order_id', orderId);

      final itemCount = (itemsData as List).length;
      final cargoDesc = '$itemCount item(s)';

      enrichedJobs.add({
        'id': shipment['id'],
        'tracking_number': shipment['tracking_number'],
        'priorityType': 'Normal Delivery',
        'pickupCity': pickupData?['wilaya'] ?? 'Unknown',
        'pickupLoc': pickupData?['full_address'] ?? 'Unknown',
        'dropoffCity': dropoffData?['wilaya'] ?? 'Unknown',
        'dropoffLoc': dropoffData?['full_address'] ?? 'Unknown',
        'distance': 'N/A',
        'cargo': cargoDesc,
        'price':
            '${(num.tryParse(orderData['delivery_price']?.toString() ?? '0') ?? 0).toStringAsFixed(0)} DA',
      });
    }

    return enrichedJobs;
  }

  /// Retrieves a driver's historical list of successfully completed deliveries with details.
  Future<List<Map<String, dynamic>>> getCompletedShipmentsForDriver({
    required String driverId,
  }) async {
    final shipmentsData = await _supabase
        .from('shipments')
        .select()
        .eq('deliveryman_id', driverId)
        .eq('status', ShipmentStatus.delivered.toDbString())
        .order('created_at', ascending: false);

    final List<Map<String, dynamic>> result = [];

    for (var s in shipmentsData as List<dynamic>) {
      final shipment = s as Map<String, dynamic>;
      final orderId = shipment['order_id'] as String;

      final orderData = await _supabase
          .from('orders')
          .select()
          .eq('id', orderId)
          .maybeSingle();

      if (orderData == null) continue;

      final wholesalerId = orderData['wholesaler_id'] as String?;
      final retailerId = orderData['retailer_id'] as String?;

      final pickupData = wholesalerId != null
          ? await _supabase
              .from('businesses')
              .select('wilaya, store_name')
              .eq('id', wholesalerId)
              .maybeSingle()
          : null;

      final dropoffData = retailerId != null
          ? await _supabase
              .from('businesses')
              .select('wilaya')
              .eq('id', retailerId)
              .maybeSingle()
          : null;

      final itemsData = await _supabase
          .from('order_items')
          .select('id')
          .eq('order_id', orderId);
      final itemCount = (itemsData as List).length;

      result.add({
        'id': shipment['id'],
        'orderId': orderId,
        'trackingNumber': shipment['tracking_number'],
        'deliveredAt': shipment['delivered_at'] ?? shipment['created_at'],
        'pickupCity': pickupData?['wilaya'] ?? 'Unknown',
        'dropoffCity': dropoffData?['wilaya'] ?? 'Unknown',
        'wholesalerName': pickupData?['store_name'] ?? '—',
        'retailerId': retailerId,
        'wholesalerId': wholesalerId,
        'cargo': '$itemCount item(s)',
        'earnings': (orderData['delivery_price'] as num?)?.toInt() ?? 0,
        'deliverymanRatedRetailer':
            orderData['deliveryman_rated_retailer'] as bool? ?? false,
        'deliverymanRatedWholesaler':
            orderData['deliveryman_rated_wholesaler'] as bool? ?? false,
      });
    }

    return result;
  }

  /// Fetches ongoing assigned shipments for a specific driver along with full route details.
  Future<List<Map<String, dynamic>>> getActiveJobsWithDetails({
    required String driverId,
  }) async {
    final shipmentsData = await _supabase
        .from('shipments')
        .select()
        .eq('deliveryman_id', driverId)
        .or('status.eq.${ShipmentStatus.assigned.toDbString()},status.eq.${ShipmentStatus.pickedUp.toDbString()},status.eq.${ShipmentStatus.inTransit.toDbString()}')
        .order('created_at', ascending: false);

    final List<Map<String, dynamic>> enrichedJobs = [];

    for (var s in shipmentsData as List<dynamic>) {
      final shipment = s as Map<String, dynamic>;
      final orderId = shipment['order_id'] as String;

      final orderData = await _supabase
          .from('orders')
          .select()
          .eq('id', orderId)
          .maybeSingle();

      if (orderData == null) continue;

      final wholesalerId = orderData['wholesaler_id'] as String?;
      final retailerId = orderData['retailer_id'] as String?;

      final pickupData = wholesalerId != null
          ? await _supabase
              .from('businesses')
              .select('wilaya, full_address, store_name')
              .eq('id', wholesalerId)
              .maybeSingle()
          : null;

      final dropoffData = retailerId != null
          ? await _supabase
              .from('businesses')
              .select('wilaya, full_address, store_name')
              .eq('id', retailerId)
              .maybeSingle()
          : null;

      final itemsData = await _supabase
          .from('order_items')
          .select('id')
          .eq('order_id', orderId);

      final itemCount = (itemsData as List).length;
      final cargoDesc = '$itemCount item(s)';

      enrichedJobs.add({
        'id': shipment['id'],
        'tracking_number': shipment['tracking_number'],
        'status': shipment['status'],
        'pickupCity': pickupData?['wilaya'] ?? 'Unknown',
        'pickupLoc': pickupData?['full_address'] ?? 'Unknown',
        'wholesalerName': pickupData?['store_name'] ?? 'Unknown',
        'dropoffCity': dropoffData?['wilaya'] ?? 'Unknown',
        'dropoffLoc': dropoffData?['full_address'] ?? 'Unknown',
        'retailerName': dropoffData?['store_name'] ?? 'Unknown',
        'cargo': cargoDesc,
        'price':
            '${(num.tryParse(orderData['delivery_price']?.toString() ?? '0') ?? 0).toStringAsFixed(0)} DA',
        'createdAt': shipment['created_at'],
      });
    }

    return enrichedJobs;
  }

  /// Updates a shipment's status to picked up and sets the current pickup time.
  Future<void> markAsPickedUp({required String shipmentId}) async {
    final res = await _supabase
        .from('shipments')
        .update({
          'status': ShipmentStatus.pickedUp.toDbString(),
          'pickup_time': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', shipmentId)
        .select('order_id')
        .maybeSingle();

    if (res != null && res['order_id'] != null) {
      await _supabase
          .from('orders')
          .update({'status': OrderStatus.shipped.name}).eq(
              'id', res['order_id'] as String);
    }
  }

  /// Updates a shipment's status to in-transit, indicating it is on the way to the dropoff.
  Future<void> markAsInTransit({required String shipmentId}) async {
    final res = await _supabase
        .from('shipments')
        .update({
          'status': ShipmentStatus.inTransit.toDbString(),
        })
        .eq('id', shipmentId)
        .select('order_id')
        .maybeSingle();

    if (res != null && res['order_id'] != null) {
      await _supabase
          .from('orders')
          .update({'status': OrderStatus.shipped.name}).eq(
              'id', res['order_id'] as String);
    }
  }

  /// Marks a shipment and its linked order as successfully delivered.
  Future<void> markAsDelivered({
    required String shipmentId,
  }) async {
    final now = DateTime.now().toUtc();
    final res = await _supabase
        .from('shipments')
        .update({
          'status': ShipmentStatus.delivered.toDbString(),
          'delivered_at': now.toIso8601String(),
          'created_at':
              now.toIso8601String(), // Update so it counts for Today in stats
        })
        .eq('id', shipmentId)
        .select('order_id')
        .maybeSingle();

    if (res != null && res['order_id'] != null) {
      await _supabase
          .from('orders')
          .update({'status': OrderStatus.delivered.name}).eq(
              'id', res['order_id'] as String);
    }
  }

  /// Calculates the cumulative earnings for a driver based on their completed deliveries for the current day.
  Future<double> getTodayEarningsForDriver(String driverId) async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day).toUtc();

    // 1. Get all delivered shipments for today
    final shipmentsData = await _supabase
        .from('shipments')
        .select('order_id')
        .eq('deliveryman_id', driverId)
        .eq('status', ShipmentStatus.delivered.toDbString())
        .gte('created_at', startOfDay.toIso8601String());

    if (shipmentsData == null || (shipmentsData as List).isEmpty) return 0.0;

    final orderIds =
        (shipmentsData as List).map((s) => s['order_id'] as String).toList();

    // 2. Fetch all corresponding delivery prices in one batch
    final ordersData = await _supabase
        .from('orders')
        .select('delivery_price')
        .inFilter('id', orderIds);

    double total = 0;
    for (final o in ordersData as List) {
      final price = num.tryParse(o['delivery_price']?.toString() ?? '0') ?? 0;
      total += price.toDouble();
    }
    return total;
  }

  /// Calculates the cumulative earnings for a driver based on all their completed deliveries.
  Future<double> getTotalEarningsForDriver(String driverId) async {
    // 1. Get all delivered shipments
    final shipmentsData = await _supabase
        .from('shipments')
        .select('order_id')
        .eq('deliveryman_id', driverId)
        .eq('status', ShipmentStatus.delivered.toDbString());

    if (shipmentsData == null || (shipmentsData as List).isEmpty) return 0.0;

    final orderIds =
        (shipmentsData as List).map((s) => s['order_id'] as String).toList();

    // 2. Fetch all corresponding delivery prices in one batch
    final ordersData = await _supabase
        .from('orders')
        .select('delivery_price')
        .inFilter('id', orderIds);

    double total = 0;
    for (final o in ordersData as List) {
      final price = num.tryParse(o['delivery_price']?.toString() ?? '0') ?? 0;
      total += price.toDouble();
    }
    return total;
  }

  /// Calculates the total number of completed deliveries for a driver.
  Future<int> numberOfShipmentsForDriver(String driverId) async {
    final res = await _supabase
        .from('shipments')
        .select('id')
        .eq('deliveryman_id', driverId)
        .eq('status', ShipmentStatus.delivered.toDbString())
        .count(CountOption.exact);
    return res.count;
  }
}
