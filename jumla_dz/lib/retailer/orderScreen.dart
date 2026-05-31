import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:b2b_app_/services/auth_service.dart';
import 'package:shared_models/src/order.dart';
import 'package:shared_models/src/enums.dart';

import 'package:b2b_app_/shared/widgets/rating_popup.dart';
import 'package:b2b_backend/repositories/profileRepository.dart';
import 'home.dart';
import 'CartScreen.dart';
import 'profile.dart';


class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  // Brand Colors
  final Color primaryContainer = const Color(0xFF30364F);
  final Color textMuted = const Color(0xFFACBAC4);
  final Color textDark = const Color(0xFF1A1A2E);
  final Color successGreen = const Color(0xFF2E7D32);
  final Color priceTagBg = const Color(0xFFF0F0DB);

  final AuthService _authService = AuthService();
  bool _isLoading = true;
  List<Order> _allOrders = [];
  Map<String, String> _wholesalerNames = {};
  
  // 0: Pending, 1: Active, 2: Completed
  int _selectedTabIndex = 0;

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

      final res = await http.get(Uri.parse('$baseUrl/order'), headers: headers);
      if (res.statusCode == 200) {
        final List<dynamic> data = jsonDecode(res.body);
        final fetchedOrders = data.map((json) => Order.fromJson(json)).toList();
        
        // Fetch wholesaler names from supabase directly
        final Set<String> wholesalerIds = fetchedOrders
            .map((e) => e.wholesalerId)
            .whereType<String>()
            .toSet();

        if (wholesalerIds.isNotEmpty) {
          final businessesRes = await Supabase.instance.client
              .from('businesses')
              .select('id, store_name')
              .inFilter('id', wholesalerIds.toList());
          
          for (var b in businessesRes) {
            _wholesalerNames[b['id']] = b['store_name'] ?? 'Unknown Store';
          }
        }

        setState(() {
          _allOrders = fetchedOrders;
        });

        // Triggering automatic popup is now disabled as per new requirements
        // _checkAndShowRatingPopup(fetchedOrders);
      }
    } catch (e) {
      debugPrint('Error fetching orders: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // Automatic popup removed in favor of contextual buttons
  /*
  void _checkAndShowRatingPopup(List<Order> orders) {
    ...
  }
  */

  List<Order> get _filteredOrders {
    if (_selectedTabIndex == 0) {
      // Unconfirmed (Pending Carts)
      return _allOrders.where((o) => o.status == OrderStatus.pending).toList();
    } else if (_selectedTabIndex == 1) {
      // Active
      return _allOrders.where((o) => 
        o.status == OrderStatus.processing || o.status == OrderStatus.shipped
      ).toList();
    } else {
      // Completed or higher
      return _allOrders.where((o) => 
        o.status == OrderStatus.delivered || o.status == OrderStatus.cancelled
      ).toList();
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Unknown Date';
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final hour = date.hour == 0 ? 12 : (date.hour > 12 ? date.hour - 12 : date.hour);
    final period = date.hour < 12 ? 'AM' : 'PM';
    final min = date.minute.toString().padLeft(2, '0');
    return '${months[date.month - 1]} ${date.day}, ${date.year} - $hour:$min $period';
  }

  int _getStepForStatus(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return 1;
      case OrderStatus.processing:
        return 2;
      case OrderStatus.shipped:
        return 3;
      case OrderStatus.delivered:
        return 4;
      default:
        return 1;
    }
  }

  Color _getColorForStatus(OrderStatus status) {
    if (status == OrderStatus.delivered) return successGreen;
    if (status == OrderStatus.shipped) return Colors.blue;
    if (status == OrderStatus.cancelled) return Colors.red;
    return const Color(0xFF536069); // Default muted
  }

  @override
  Widget build(BuildContext context) {
    final displayOrders = _filteredOrders;
    // Sort displaying orders by createdAt descending
    displayOrders.sort((a, b) => (b.createdAt ?? DateTime(2000)).compareTo(a.createdAt ?? DateTime(2000)));

    final pendingCount = _allOrders.where((o) => o.status == OrderStatus.pending).length;
    final activeCount = _allOrders.where((o) => o.status == OrderStatus.processing || o.status == OrderStatus.shipped).length;

    return Scaffold(
      appBar: _buildAppBar(pendingCount, activeCount),
      body: _isLoading 
        ? Center(child: CircularProgressIndicator(color: primaryContainer))
        : displayOrders.isEmpty
          ? Center(child: Text('No orders found in this section', style: TextStyle(color: textMuted)))
          : RefreshIndicator(
              onRefresh: _fetchOrders,
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                itemCount: displayOrders.length,
                itemBuilder: (context, index) {
                  final order = displayOrders[index];
                  final storeName = _wholesalerNames[order.wholesalerId] ?? 'Unknown Wholesaler';
                  
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: _buildOrderCard(
                      order: order,
                      dateTime: _formatDate(order.createdAt),
                      wholesalerName: storeName,
                      currentStep: _getStepForStatus(order.status),
                    ),
                  );
                },
              ),
          ),
      floatingActionButton: FloatingActionButton(
        onPressed: _fetchOrders,
        backgroundColor: primaryContainer,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        elevation: 8,
        child: const Icon(Icons.refresh, color: Colors.white, size: 28),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  PreferredSizeWidget _buildAppBar(int pendingCount, int activeCount) {
    return AppBar(
      backgroundColor: primaryContainer,
      elevation: 0,
      centerTitle: true,
      title: const Text(
        'Orders',
        style: TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.5,
        ),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(48),
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: textMuted.withOpacity(0.3), width: 1),
            ),
          ),
          child: Row(
            children: [
              _buildTab('Unconfirmed', 0, isActive: _selectedTabIndex == 0),
              _buildTab('Active', 1, isActive: _selectedTabIndex == 1),
              _buildTab('Completed', 2, isActive: _selectedTabIndex == 2),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTab(String text, int index, {required bool isActive}) {
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTabIndex = index),
        child: Container(
          padding: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.transparent, // expand touch area
            border: Border(
              bottom: BorderSide(
                color: isActive ? priceTagBg : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isActive ? Colors.white : textMuted,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOrderCard({
    required Order order,
    required String dateTime,
    required String wholesalerName,
    required int currentStep,
  }) {
    final orderStatus = order.status;
    final statusColor = _getColorForStatus(orderStatus);
    final statusBgColor = statusColor.withOpacity(0.15);
    final showTrackingActions = orderStatus == OrderStatus.shipped || orderStatus == OrderStatus.processing;
    final price = '${order.totalPrice.toStringAsFixed(0)} DA';
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFC7C6CE).withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Section
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: statusBgColor.withOpacity(0.5),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.receipt_long, size: 14, color: primaryContainer),
                        const SizedBox(width: 6),
                        Text(
                          order.orderCode,
                          style: TextStyle(
                            color: primaryContainer,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      dateTime,
                      style: TextStyle(color: textMuted, fontSize: 11),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusBgColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    orderStatus.name.toUpperCase(),
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Divider(height: 1, color: textMuted.withOpacity(0.15)),

          // Wholesaler Section
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: primaryContainer.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.warehouse, color: primaryContainer, size: 18),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          wholesalerName,
                          style: TextStyle(color: textDark, fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                        if (orderStatus == OrderStatus.pending)
                          Text('UNCONFIRMED CART', style: TextStyle(color: Colors.orange, fontSize: 10, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: priceTagBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: textMuted.withOpacity(0.5)),
                  ),
                  child: Text(
                    price,
                    style: TextStyle(color: primaryContainer, fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),

          // Stepper Section
          if (orderStatus != OrderStatus.pending && orderStatus != OrderStatus.cancelled)
             Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ORDER PROGRESS',
                    style: TextStyle(color: textMuted, fontSize: 10, fontWeight: FontWeight.w600, letterSpacing: 0.8),
                  ),
                  const SizedBox(height: 10),
                  _buildStepper(currentStep: currentStep),
                ],
              ),
            ),

          // Tracking Actions
          if (showTrackingActions)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {},
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryContainer,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: const Icon(Icons.map, size: 16),
                      label: const Text('Track Order', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              ),
            ),
            
          // If Pending cart, show confirm action
          if (orderStatus == OrderStatus.pending)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        // Navigate to Cart screen assuming it picks up pending naturally
                        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const OrderDetailsScreen()));
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: const Icon(Icons.shopping_cart_checkout, size: 16),
                      label: const Text('Review & Confirm', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              ),
            ),
            
          // --- RATING BUTTONS (Contextual) ---
          if (orderStatus == OrderStatus.delivered)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Divider(height: 24, color: textMuted.withOpacity(0.1)),
                  const Text(
                    'RATE YOUR EXPERIENCE',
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
                      // Button: Rate Wholesaler
                      if (order.wholesalerId != null && !order.retailerRatedWholesaler)
                        Expanded(
                          child: _buildRatingButton(
                            label: 'Wholesaler',
                            onPressed: () => _openRatingDialog(
                              orderId: order.id,
                              targetId: order.wholesalerId!,
                              targetName: wholesalerName,
                              flag: 'retailer_rated_wholesaler',
                            ),
                          ),
                        ),
                      
                      if (order.wholesalerId != null && !order.retailerRatedWholesaler && 
                          order.deliverymanId != null && !order.retailerRatedDeliveryman)
                        const SizedBox(width: 12),

                      // Button: Rate Deliveryman
                      if (order.deliverymanId != null && !order.retailerRatedDeliveryman)
                        Expanded(
                          child: _buildRatingButton(
                            label: 'Deliveryman',
                            icon: Icons.local_shipping_outlined,
                            onPressed: () => _openRatingDialog(
                              orderId: order.id,
                              targetId: order.deliverymanId!,
                              targetName: 'Deliveryman', // Could fetch actual name if available
                              flag: 'retailer_rated_deliveryman',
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
    IconData icon = Icons.store_outlined,
  }) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: primaryContainer,
        elevation: 0,
        side: BorderSide(color: primaryContainer.withOpacity(0.2)),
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
    required String orderId,
    required String targetId,
    required String targetName,
    required String flag,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => RatingPopupWidget(
        orderId: orderId,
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

  Widget _buildStepper({required int currentStep}) {
    double progressWidth = 0.0;
    if (currentStep == 2) progressWidth = 0.33;
    if (currentStep == 3) progressWidth = 0.66;
    if (currentStep >= 4) progressWidth = 1.0;

    return Stack(
      children: [
        Positioned(
          top: 15,
          left: 15,
          right: 15,
          child: Container(height: 2, color: textMuted.withOpacity(0.3)),
        ),
        Positioned(
          top: 15,
          left: 15,
          right: 15,
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: progressWidth,
              child: Container(height: 2, color: successGreen),
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildStepItem(label: 'Sent', icon: Icons.check, isCompleted: currentStep > 1, isActive: currentStep == 1),
            _buildStepItem(label: 'Preparing', icon: currentStep > 2 ? Icons.check : Icons.inventory_2, isCompleted: currentStep > 2, isActive: currentStep == 2),
            _buildStepItem(label: 'On the Way', icon: Icons.local_shipping, isCompleted: currentStep > 3, isActive: currentStep == 3),
            _buildStepItem(label: 'Delivered', icon: Icons.check_circle, isCompleted: currentStep > 4, isActive: currentStep == 4),
          ],
        ),
      ],
    );
  }

  Widget _buildStepItem({required String label, required IconData icon, required bool isCompleted, required bool isActive}) {
    Color bgColor;
    Color iconColor;
    Color textColor;

    if (isCompleted) {
      bgColor = successGreen;
      iconColor = Colors.white;
      textColor = textDark;
    } else if (isActive) {
      bgColor = primaryContainer;
      iconColor = Colors.white;
      textColor = textDark;
    } else {
      bgColor = textMuted.withOpacity(0.2);
      iconColor = textMuted;
      textColor = textMuted;
    }

    return SizedBox(
      width: 55,
      child: Column(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: bgColor,
              shape: BoxShape.circle,
              boxShadow: isActive ? [ BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 6, offset: const Offset(0, 2)) ] : [],
            ),
            child: Icon(icon, color: iconColor, size: 15),
          ),
          const SizedBox(height: 4),
          Text(label, textAlign: TextAlign.center, style: TextStyle(color: textColor, fontSize: 9, fontWeight: isActive ? FontWeight.bold : FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: primaryContainer,
        border: Border(top: BorderSide(color: textMuted.withOpacity(0.1), width: 1)),
        boxShadow: [ BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, -4)) ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(icon: Icons.home, label: 'Home', isActive: false),
          _buildNavItem(icon: Icons.receipt_long, label: 'Orders', isActive: true),
          _buildNavItem(icon: Icons.shopping_cart, label: 'Cart', isActive: false),
          _buildNavItem(icon: Icons.person, label: 'Profile', isActive: false),
        ],
      ),
    );
  }

  Widget _buildNavItem({required IconData icon, required String label, required bool isActive}) {
    final color = isActive ? Colors.white : textMuted;
    return InkWell(
      onTap: () {
        if (isActive) return;
        switch (label) {
          case 'Home':
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MarketplaceScreen()));
            break;
          case 'Orders':
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const OrderHistoryScreen()));
            break;
          case 'Cart':
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const OrderDetailsScreen()));
            break;
          case 'Profile':
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const BusinessProfileScreen()));
            break;
        }
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 4),
          Text(label.toUpperCase(), style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.0)),
        ],
      ),
    );
  }
}
