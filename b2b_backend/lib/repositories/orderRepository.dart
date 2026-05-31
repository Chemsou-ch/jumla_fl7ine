import 'package:supabase/supabase.dart';
import 'package:shared_models/src/order.dart';
import 'package:shared_models/src/order_item.dart';
import 'package:shared_models/src/enums.dart';

class OrderRepository {
  OrderRepository(this._supabase);
  final SupabaseClient _supabase;

  final String _ordersTable = 'orders';
  final String _itemsTable = 'order_items';

  // creates a new order at status=pending with 0 total — items added separately
  Future<Order> createOrder({
    required String id,
    required String retailerId,
    required String wholesalerId,
    required String orderCode,
  }) async {
    final data = await _supabase
        .from(_ordersTable)
        .insert({
          'id': id,
          'retailer_id': retailerId,
          'wholesaler_id': wholesalerId,
          'order_code': orderCode,
          'total_price': 0.0,
          'status': OrderStatus.pending.name
        })
        .select()
        .maybeSingle();

    if (data == null) {
      throw Exception('Failed to create order record.');
    }

    return Order.fromJson(data);
  }

  // all orders placed by this retailer
  Future<List<Order>> fetchOrders(String retailerId) async {
    final List<dynamic> data = await _supabase
        .from(_ordersTable)
        .select()
        .eq('retailer_id', retailerId);

    return data
        .map((item) => Order.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  // all orders received by this wholesaler
  Future<List<Order>> fetchWholesalerOrders(String wholesalerId) async {
    final List<dynamic> data = await _supabase
        .from(_ordersTable)
        .select()
        .eq('wholesaler_id', wholesalerId);

    return data
        .map((item) => Order.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  // line items for a given order
  Future<List<OrderItem>> fetchOrderItems(String orderId) async {
    final List<dynamic> data =
        await _supabase.from(_itemsTable).select().eq('order_id', orderId);

    return data
        .map((item) => OrderItem.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  // inserts the item then recalculates the order total
  Future<OrderItem> addOrderItem(OrderItem item) async {
    final data = await _supabase
        .from(_itemsTable)
        .insert(item.toJson())
        .select()
        .maybeSingle();

    if (data == null) {
      throw Exception('Failed to add order item.');
    }

    await _updateOrderTotalCost(item.orderId);

    return OrderItem.fromJson(data);
  }

  // update qty and unit price, then sync the order total
  Future<OrderItem> updateOrderItemQuantity({
    required String itemId,
    required String orderId,
    required int newQuantity,
    required double unitPrice,
  }) async {
    final data = await _supabase
        .from(_itemsTable)
        .update({
          'quantity': newQuantity,
          'unit_price': unitPrice,
        })
        .eq('id', itemId)
        .select()
        .maybeSingle();

    if (data == null) {
      throw Exception('Failed to update order item quantity.');
    }

    await _updateOrderTotalCost(orderId);

    return OrderItem.fromJson(data);
  }

  // removes item and recalculates total
  Future<void> deleteOrderItem(
      {required String itemId, required String orderId}) async {
    await _supabase.from(_itemsTable).delete().eq('id', itemId);

    await _updateOrderTotalCost(orderId);
  }

  // hard delete — make sure items are cascaded in db schema
  Future<void> deleteOrder(String orderId) async {
    await _supabase.from(_ordersTable).delete().eq('id', orderId);
  }

  // moves order to processing; if delivery price provided, creates the shipment row too
  Future<void> checkoutOrder({
    required String orderId,
    double? deliveryPrice,
  }) async {
    final now = DateTime.now().toUtc();
    final updateData = <String, dynamic>{
      'status': OrderStatus.processing.name,
      'created_at': now.toIso8601String(),
    };
    if (deliveryPrice != null) {
      updateData['delivery_price'] = deliveryPrice;
    }

    await _supabase.from(_ordersTable).update(updateData).eq('id', orderId);

    if (deliveryPrice != null) {
      final now = DateTime.now().toUtc();
      await _supabase.from('shipments').insert({
        'order_id': orderId,
        'tracking_number':
            'TRK-${orderId.substring(orderId.length > 8 ? orderId.length - 8 : 0)}',
        'estimated_arrival': now.add(const Duration(days: 3)).toIso8601String(),
        'status': ShipmentStatus.pending.toDbString(),
        'created_at': now.toIso8601String(),
      });
    }
  }

  // generic status update — used by admin and driver flows
  Future<void> updateOrderStatus(String orderId, OrderStatus status) async {
    await _supabase
        .from(_ordersTable)
        .update({'status': status.name}).eq('id', orderId);
  }

  Future<void> _updateOrderTotalCost(String orderId) async {
    try {
      final items = await fetchOrderItems(orderId);

      double newTotal = 0.0;
      for (var item in items) {
        newTotal += item.totalPrice;
      }

      await _supabase
          .from(_ordersTable)
          .update({'total_price': newTotal}).eq('id', orderId);
    } catch (e) {
      print('Failed to recalculate order total: $e');
      rethrow;
    }
  }

  // total order count for a wholesaler (all time)
  Future<int> numberOfOrders({required String wholesaler_id}) async {
    final res = await _supabase
        .from('orders')
        .select('id')
        .eq('wholesaler_id', wholesaler_id)
        .count(CountOption.exact);
    return res.count;
  }

  // total order count for a retailer (all time)
  Future<int> numberOfRetailerOrders({required String retailer_id}) async {
    final res = await _supabase
        .from('orders')
        .select('id')
        .eq('retailer_id', retailer_id)
        .count(CountOption.exact);
    return res.count;
  }

  // sums total_price for a retailer's confirmed orders (all time)
  Future<double> calculateTotalSpend({required String retailerId}) async {
    final List<dynamic> data = await _supabase
        .from(_ordersTable)
        .select('total_price')
        .eq('retailer_id', retailerId)
        .neq('status', OrderStatus.pending.name);

    double totalSpend = 0.0;
    for (final item in data) {
      totalSpend += (item['total_price'] as num).toDouble();
    }
    return totalSpend;
  }

  // sums total_price for a wholesaler's confirmed orders (all time)
  Future<double> calculateTotalEarnings({required String wholesalerId}) async {
    final List<dynamic> data = await _supabase
        .from(_ordersTable)
        .select('total_price')
        .eq('wholesaler_id', wholesalerId)
        .neq('status', OrderStatus.pending.name);

    double totalEarnings = 0.0;
    for (final item in data) {
      totalEarnings += (item['total_price'] as num).toDouble();
    }
    return totalEarnings;
  }

  // confirmed orders for a wholesaler on a specific day (excludes cancelled)
  Future<int> numberOfDailyOrders({
    required String wholesalerId,
    required DateTime date,
  }) async {
    final startOfDay = DateTime(date.year, date.month, date.day).toUtc();
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final res = await _supabase
        .from(_ordersTable)
        .select('id')
        .eq('wholesaler_id', wholesalerId)
        .neq('status', OrderStatus.cancelled.name)
        .gte('created_at', startOfDay.toIso8601String())
        .lt('created_at', endOfDay.toIso8601String())
        .count(CountOption.exact);

    return res.count;
  }

  // sums total_price for a wholesaler's confirmed orders on a given day
  Future<double> calculateDailyRevenue({
    required String wholesalerId,
    required DateTime date,
  }) async {
    final startOfDay = DateTime(date.year, date.month, date.day).toUtc();
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final List<dynamic> data = await _supabase
        .from(_ordersTable)
        .select('total_price')
        .eq('wholesaler_id', wholesalerId)
        .neq('status', OrderStatus.cancelled.name)
        .gte('created_at', startOfDay.toIso8601String())
        .lt('created_at', endOfDay.toIso8601String());

    double totalRevenue = 0.0;
    for (final item in data) {
      totalRevenue += (item['total_price'] as num).toDouble();
    }

    return totalRevenue;
  }
}
