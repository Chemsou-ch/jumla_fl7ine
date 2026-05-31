import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_models/src/order.dart';
import 'package:shared_models/src/order_item.dart';
import 'package:shared_models/src/enums.dart';
import 'package:b2b_app_/services/auth_service.dart';

import 'dashboard.dart';
import 'productCreateScreen.dart';
import 'profile.dart';
import 'package:b2b_app_/shared/widgets/rating_popup.dart';
import 'package:b2b_backend/repositories/profileRepository.dart';

class IncomingOrdersScreen extends StatefulWidget {
  const IncomingOrdersScreen({Key? key}) : super(key: key);

  @override
  State<IncomingOrdersScreen> createState() => _IncomingOrdersScreenState();
}

class _IncomingOrdersScreenState extends State<IncomingOrdersScreen> {
  final Color primaryDark = const Color(0xFF30364F);
  final Color primaryText = const Color(0xFF1A2138);
  final Color secondaryText = const Color(0xFF536069);
  final Color successColor = const Color(0xFF2E7D32);
  final Color tertiaryFixed = const Color(0xFFE4E4CF);

  final AuthService _authService = AuthService();
  bool _isLoading = true;
  List<Order> _allOrders = [];
  Map<String, List<OrderItem>> _orderItems = {};
  Map<String, String> _retailerNames = {};
  int _selectedFilter = 0; // 0=All, 1=Processing, 2=Shipped, 3=Delivered

  @override
  void initState() {
    super.initState();
    _fetchOrders();
  }

  Future<void> _fetchOrders() async {
    setState(() => _isLoading = true);
    try {
      final session = Supabase.instance.client.auth.currentSession;
      if (session == null) return;

      final baseUrl = _authService.getBaseUrl();
      final headers = {
        'Authorization': 'Bearer ${session.accessToken}',
        'Content-Type': 'application/json',
      };

      // Fetch wholesaler orders
      final res = await http.get(Uri.parse('$baseUrl/order'), headers: headers);
      if (res.statusCode == 200) {
        final List<dynamic> data = jsonDecode(res.body);
        _allOrders = data.map((json) => Order.fromJson(json)).toList();

        // Sort by date descending
        _allOrders.sort((a, b) =>
            (b.createdAt ?? DateTime(2000)).compareTo(a.createdAt ?? DateTime(2000)));

        // Fetch items for each order
        _orderItems = {};
        for (var order in _allOrders) {
          final itemsRes = await http.get(
            Uri.parse('$baseUrl/order/${order.id}/items'),
            headers: headers,
          );
          if (itemsRes.statusCode == 200) {
            final List<dynamic> itemsData = jsonDecode(itemsRes.body);
            _orderItems[order.id] =
                itemsData.map((j) => OrderItem.fromJson(j)).toList();
          }
        }

        // Fetch retailer names
        final retailerIds = _allOrders
            .map((o) => o.retailerId)
            .whereType<String>()
            .toSet();
        if (retailerIds.isNotEmpty) {
          final profilesRes = await Supabase.instance.client
              .from('profiles')
              .select('id, full_name')
              .inFilter('id', retailerIds.toList());
          for (var p in profilesRes) {
            _retailerNames[p['id']] = p['full_name'] ?? 'Unknown Retailer';
          }
        }
      }
    } catch (e) {
      debugPrint('Error fetching wholesaler orders: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<Order> get _filteredOrders {
    switch (_selectedFilter) {
      case 1:
        return _allOrders.where((o) => o.status == OrderStatus.processing).toList();
      case 2:
        return _allOrders.where((o) => o.status == OrderStatus.shipped).toList();
      case 3:
        return _allOrders.where((o) =>
            o.status == OrderStatus.delivered || o.status == OrderStatus.cancelled).toList();
      default:
        return _allOrders.where((o) => o.status != OrderStatus.pending).toList();
    }
  }

  Future<void> _acceptOrder(Order order) async {
    try {
      final session = Supabase.instance.client.auth.currentSession;
      if (session == null) return;

      final baseUrl = _authService.getBaseUrl();
      final headers = {
        'Authorization': 'Bearer ${session.accessToken}',
        'Content-Type': 'application/json',
      };

      final res = await http.patch(
        Uri.parse('$baseUrl/order/${order.id}'),
        headers: headers,
        body: jsonEncode({'status': 'shipped'}),
      );

      if (res.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Order accepted and marked as ready!'), backgroundColor: Colors.green),
          );
        }
        await _fetchOrders();
      }
    } catch (e) {
      debugPrint('Error accepting order: $e');
    }
  }

  Future<void> _cancelOrder(Order order) async {
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Order?'),
        content: Text('Are you sure you want to cancel order ${order.orderCode}? This will delete it permanently.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Yes, Cancel', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final session = Supabase.instance.client.auth.currentSession;
      if (session == null) return;

      final baseUrl = _authService.getBaseUrl();
      final headers = {
        'Authorization': 'Bearer ${session.accessToken}',
        'Content-Type': 'application/json',
      };

      final res = await http.delete(
        Uri.parse('$baseUrl/order/${order.id}'),
        headers: headers,
      );

      if (res.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Order cancelled and deleted.'), backgroundColor: Colors.orange),
          );
        }
        await _fetchOrders();
      }
    } catch (e) {
      debugPrint('Error cancelling order: $e');
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Unknown';
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    final months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${months[date.month - 1]} ${date.day}';
  }

  @override
  Widget build(BuildContext context) {
    final orders = _filteredOrders;
    final processingCount = _allOrders.where((o) => o.status == OrderStatus.processing).length;
    final shippedCount = _allOrders.where((o) => o.status == OrderStatus.shipped).length;
    final totalActive = _allOrders.where((o) => o.status != OrderStatus.pending).length;

    return Scaffold(
      appBar: _buildAppBar(processingCount),
      body: Column(
        children: [
          _buildFilterChips(totalActive, processingCount, shippedCount),
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator(color: primaryDark))
                : orders.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.inbox, size: 64, color: secondaryText.withOpacity(0.4)),
                            const SizedBox(height: 16),
                            Text('No orders in this section',
                                style: TextStyle(color: secondaryText, fontSize: 16)),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _fetchOrders,
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          itemCount: orders.length,
                          itemBuilder: (context, index) {
                            final order = orders[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: _buildOrderCard(order),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(context),
    );
  }

  PreferredSizeWidget _buildAppBar(int newCount) {
    return AppBar(
      backgroundColor: primaryDark,
      elevation: 0,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Incoming Orders',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 20, letterSpacing: -0.5),
          ),
          Text(
            '${_allOrders.where((o) => o.status != OrderStatus.pending).length} ORDERS',
            style: const TextStyle(color: Color(0xFFACBAC4), fontSize: 11, fontWeight: FontWeight.w500, letterSpacing: 1.0),
          ),
        ],
      ),
      actions: [
        if (newCount > 0)
          Container(
            margin: const EdgeInsets.only(right: 16, top: 12, bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: successColor,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$newCount New',
              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
      ],
    );
  }

  Widget _buildFilterChips(int all, int processing, int shipped) {
    final labels = ['All ($all)', 'Processing ($processing)', 'Ready ($shipped)', 'Completed'];
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: labels.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final isActive = _selectedFilter == i;
          return GestureDetector(
            onTap: () => setState(() => _selectedFilter = i),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: isActive ? primaryText : const Color(0xFFE8E8E8),
                borderRadius: BorderRadius.circular(12),
                boxShadow: isActive
                    ? [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4)]
                    : null,
              ),
              alignment: Alignment.center,
              child: Text(
                labels[i],
                style: TextStyle(
                  color: isActive ? Colors.white : secondaryText,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                  fontSize: 14,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildOrderCard(Order order) {
    final items = _orderItems[order.id] ?? [];
    final retailerName = _retailerNames[order.retailerId] ?? 'Unknown Retailer';

    Color statusColor;
    Color statusBgColor;
    String statusText;
    bool showPulse = false;

    switch (order.status) {
      case OrderStatus.processing:
        statusColor = successColor;
        statusBgColor = const Color(0xFFE8F5E9);
        statusText = 'New';
        showPulse = true;
        break;
      case OrderStatus.shipped:
        statusColor = primaryText;
        statusBgColor = const Color(0xFFF0F0DB);
        statusText = 'Ready';
        break;
      case OrderStatus.delivered:
        statusColor = const Color(0xFF59666F);
        statusBgColor = const Color(0xFFD6E4EF);
        statusText = 'Delivered';
        break;
      case OrderStatus.cancelled:
        statusColor = Colors.red;
        statusBgColor = Colors.red.withOpacity(0.1);
        statusText = 'Cancelled';
        break;
      default:
        statusColor = secondaryText;
        statusBgColor = const Color(0xFFE8E8E8);
        statusText = order.status.name;
    }

    // Compute total from items
    double total = 0;
    for (var item in items) {
      total += item.unitPrice * item.quantity;
    }

    // Build action widget based on status
    Widget actionWidget;
    if (order.status == OrderStatus.processing) {
      actionWidget = Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => _cancelOrder(order),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                side: const BorderSide(color: Color(0xFFC7C6CE), width: 2),
              ),
              child: Text('Decline', style: TextStyle(color: secondaryText, fontWeight: FontWeight.bold, fontSize: 14)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              onPressed: () => _acceptOrder(order),
              style: ElevatedButton.styleFrom(
                backgroundColor: successColor,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 2,
              ),
              child: const Text('Accept Order', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
            ),
          ),
        ],
      );
    } else if (order.status == OrderStatus.shipped) {
      actionWidget = SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: () {},
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFE8F5E9),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: successColor.withOpacity(0.2), width: 2),
            ),
            elevation: 0,
          ),
          child: Text('Ready for Pickup', style: TextStyle(color: successColor, fontWeight: FontWeight.w800, fontSize: 14)),
        ),
      );
    } else {
      actionWidget = const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E2E2).withOpacity(0.5)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            'Order ${order.orderCode}',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A2138), letterSpacing: -0.5),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(color: statusBgColor, borderRadius: BorderRadius.circular(20)),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (showPulse) ...[
                                Container(width: 6, height: 6, decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle)),
                                const SizedBox(width: 4),
                              ],
                              Text(statusText.toUpperCase(),
                                  style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.schedule, size: 14, color: secondaryText),
                        const SizedBox(width: 4),
                        Text(_formatDate(order.createdAt), style: TextStyle(color: secondaryText, fontSize: 12)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('TOTAL', style: TextStyle(fontSize: 10, color: secondaryText, fontWeight: FontWeight.bold, letterSpacing: 1.0)),
                  const SizedBox(height: 2),
                  Text('${total.toStringAsFixed(0)} DA',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF1A2138))),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Retailer info
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFF9F9F9), borderRadius: BorderRadius.circular(12)),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: primaryDark.withOpacity(0.1),
                  child: Icon(Icons.person, color: primaryDark, size: 20),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(retailerName, style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF1A2138), fontSize: 14),
                          overflow: TextOverflow.ellipsis),
                      Text('Retailer', style: TextStyle(color: secondaryText, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Items section
          Text('ORDER ITEMS', style: TextStyle(fontSize: 10, color: secondaryText, fontWeight: FontWeight.bold, letterSpacing: 1.0)),
          const SizedBox(height: 12),
          if (items.isEmpty)
            Text('No items', style: TextStyle(color: secondaryText, fontSize: 12))
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: items.map((item) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: tertiaryFixed,
                    border: Border.all(color: const Color(0xFFC7C8B4).withOpacity(0.2)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${item.productName} ×${item.quantity}',
                    style: const TextStyle(color: Color(0xFF1A2138), fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                );
              }).toList(),
            ),
          const SizedBox(height: 24),

          // Action buttons
          actionWidget,

          // --- RATING BUTTONS (Contextual) ---
          if (order.status == OrderStatus.delivered)
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(height: 1, color: Color(0xFFE2E2E2)),
                  const SizedBox(height: 16),
                  const Text(
                    'RATE EXPERIENCE',
                    style: TextStyle(
                      color: Color(0xFFACBAC4),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      // Button: Rate Retailer
                      if (order.retailerId != null && !order.wholesalerRatedRetailer)
                        Expanded(
                          child: _buildRatingButton(
                            label: 'Retailer',
                            onPressed: () => _openRatingDialog(
                              order: order,
                              targetId: order.retailerId!,
                              targetName: retailerName,
                              flag: 'wholesaler_rated_retailer',
                            ),
                          ),
                        ),
                      
                      if (order.retailerId != null && !order.wholesalerRatedRetailer && 
                          order.deliverymanId != null && !order.wholesalerRatedDeliveryman)
                        const SizedBox(width: 12),

                      // Button: Rate Deliveryman
                      if (order.deliverymanId != null && !order.wholesalerRatedDeliveryman)
                        Expanded(
                          child: _buildRatingButton(
                            label: 'Deliveryman',
                            icon: Icons.local_shipping_outlined,
                            onPressed: () => _openRatingDialog(
                              order: order,
                              targetId: order.deliverymanId!,
                              targetName: 'Deliveryman',
                              flag: 'wholesaler_rated_deliveryman',
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRatingButton({
    required String label,
    required VoidCallback onPressed,
    IconData icon = Icons.person_outline,
  }) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: primaryDark,
        elevation: 0,
        side: BorderSide(color: primaryDark.withOpacity(0.2)),
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: Icon(icon, size: 16),
      label: Text(
        'Rate $label',
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
        overflow: TextOverflow.ellipsis,
        maxLines: 1,
      ),
    );
  }

  void _openRatingDialog({
    required Order order,
    required String targetId,
    required String targetName,
    required String flag,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => RatingPopupWidget(
        orderId: order.id,
        targetProfileId: targetId,
        targetName: targetName,
        ratingFlagColumn: flag,
        profileRepository: ProfileRepository(Supabase.instance.client),
      ),
    ).then((result) {
      if (result == true) {
        _fetchOrders();
      }
    });
  }

  Widget _buildBottomNav(BuildContext context) {
    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: primaryDark,
        border: Border(top: BorderSide(color: const Color(0xFFACBAC4).withOpacity(0.3))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(Icons.dashboard, 'Dashboard', onTap: () {
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const DashboardScreen()));
          }),
          _buildNavItem(Icons.shopping_cart, 'Orders', isActive: true),
          _buildNavItem(Icons.add_circle, 'Add Product', onTap: () {
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const AddNewProductScreen()));
          }),
          _buildNavItem(Icons.person, 'Profile', onTap: () {
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const BusinessProfileScreen()));
          }),
        ],
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, {bool isActive = false, VoidCallback? onTap}) {
    final color = isActive ? Colors.white : const Color(0xFFACBAC4);
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 4),
          Text(label.toUpperCase(),
              style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w500, letterSpacing: 0.5)),
        ],
      ),
    );
  }
}
