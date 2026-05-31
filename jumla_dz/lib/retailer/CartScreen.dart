import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_models/src/order.dart';
import 'package:shared_models/src/order_item.dart';
import 'package:shared_models/src/enums.dart';
import '../services/auth_service.dart';
import 'home.dart';
import 'orderScreen.dart';
import 'profile.dart';

class OrderDetailsScreen extends StatefulWidget {
  const OrderDetailsScreen({Key? key}) : super(key: key);

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen> {
  final AuthService _authService = AuthService();
  Order? _currentOrder;
  List<OrderItem> _items = [];
  bool _isLoading = true;
  String _wholesalerName = 'Loading...';
  Map<String, String> _productImages = {};
  final TextEditingController _deliveryPriceController = TextEditingController();

  // Colors extracted from Tailwind config
  final Color primaryColor = const Color(0xFF1A2138);
  final Color secondaryColor = const Color(0xFF536069);
  final Color surfaceColor = const Color(0xFFFFFFFF);
  final Color primaryContainer = const Color(0xFF30364F);
  final Color surfaceContainer = const Color(0xFFEEEEEE);

  @override
  void initState() {
    super.initState();
    _deliveryPriceController.addListener(() {
      setState(() {});
    });
    _fetchCart();
  }

  @override
  void dispose() {
    _deliveryPriceController.dispose();
    super.dispose();
  }

  double _getDeliveryPrice() {
    return double.tryParse(_deliveryPriceController.text) ?? 0.0;
  }

  double _computeTotal() {
    double total = 0;
    for (var item in _items) {
      total += item.unitPrice * item.quantity;
    }
    return total + _getDeliveryPrice();
  }

  Future<void> _fetchCart() async {
    setState(() => _isLoading = true);
    try {
      final session = Supabase.instance.client.auth.currentSession;
      if (session == null) return;

      final accessToken = session.accessToken;
      final headers = {
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
      };
      final baseUrl = _authService.getBaseUrl();

      // 1. Fetch orders
      final res = await http.get(Uri.parse('$baseUrl/order'), headers: headers);
      if (res.statusCode == 200) {
        final List<dynamic> data = jsonDecode(res.body);
        final List<Order> orders =
            data.map((json) => Order.fromJson(json)).toList();

        // 2. Find pending order (Cart)
        try {
          _currentOrder =
              orders.firstWhere((o) => o.status == OrderStatus.pending);
        } catch (e) {
          _currentOrder = null;
        }

        if (_currentOrder != null) {
          // 3. Fetch items
          final itemsRes = await http.get(
              Uri.parse('$baseUrl/order/${_currentOrder!.id}/items'),
              headers: headers);
          if (itemsRes.statusCode == 200) {
            final List<dynamic> itemsData = jsonDecode(itemsRes.body);
            _items = itemsData.map((json) => OrderItem.fromJson(json)).toList();
          }

          // 3b. Fetch product images from DB
          if (_items.isNotEmpty) {
            final productIds = _items.map((i) => i.productId).toList();
            final productsRes = await Supabase.instance.client
                .from('products')
                .select('id, imageUrl')
                .inFilter('id', productIds);
            _productImages = {};
            for (var p in productsRes) {
              if (p['imageUrl'] != null) {
                _productImages[p['id']] = p['imageUrl'];
              }
            }
          }

          // 4. Try fetching wholesaler name from DB directly for convenience
          if (_currentOrder!.wholesalerId != null &&
              _currentOrder!.wholesalerId!.isNotEmpty) {
            final wsRes = await Supabase.instance.client
                .from('businesses')
                .select('store_name')
                .eq('id', _currentOrder!.wholesalerId!)
                .maybeSingle();
            if (wsRes != null) {
              _wholesalerName = wsRes['store_name'] ?? 'Unknown Wholesaler';
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error fetching cart: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _updateQuantity(OrderItem item, int delta) async {
    final newQuantity = item.quantity + delta;
    if (newQuantity <= 0) {
      return _deleteItem(item.id);
    }
    
    setState(() => _isLoading = true);
    try {
      final session = Supabase.instance.client.auth.currentSession;
      final baseUrl = _authService.getBaseUrl();
      final headers = {
        'Authorization': 'Bearer ${session!.accessToken}',
        'Content-Type': 'application/json',
      };

      final res = await http.patch(
        Uri.parse('$baseUrl/order/${_currentOrder!.id}/items/${item.id}'),
        headers: headers,
        body: jsonEncode({
          'quantity': newQuantity,
          'unit_price': item.unitPrice,
        }),
      );

      if (res.statusCode == 200) {
        await _fetchCart();
      } else {
        if(mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      debugPrint('Error updating quantity: $e');
      if(mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteItem(String itemId) async {
    setState(() => _isLoading = true);
    try {
      final session = Supabase.instance.client.auth.currentSession;
      final baseUrl = _authService.getBaseUrl();
      final headers = {
        'Authorization': 'Bearer ${session!.accessToken}',
        'Content-Type': 'application/json',
      };

      final res = await http.delete(
        Uri.parse('$baseUrl/order/${_currentOrder!.id}/items/$itemId'),
        headers: headers,
      );

      if (res.statusCode == 200) {
        await _fetchCart();
      } else {
        if(mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      debugPrint('Error deleting item: $e');
      if(mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _checkoutOrder() async {
    if (_currentOrder == null || _items.isEmpty) return;
    
    setState(() => _isLoading = true);
    try {
      final session = Supabase.instance.client.auth.currentSession;
      final baseUrl = _authService.getBaseUrl();
      final headers = {
        'Authorization': 'Bearer ${session!.accessToken}',
        'Content-Type': 'application/json',
      };

      final res = await http.post(
        Uri.parse('$baseUrl/order/${_currentOrder!.id}/checkout'),
        headers: headers,
        body: jsonEncode({
          'delivery_price': _getDeliveryPrice(),
        }),
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        if (mounted) {
           ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Order confirmed successfully!'), backgroundColor: Colors.green));
           Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MarketplaceScreen()));
        }
      } else {
        throw Exception('Failed to checkout');
      }
    } catch (e) {
      debugPrint('Error checking out: $e');
      if (mounted) {
         ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to confirm order.'), backgroundColor: Colors.red));
         setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: primaryColor))
          : _currentOrder == null || _items.isEmpty
              ? _buildEmptyCart()
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildWholesalerInfo(),
                      const SizedBox(height: 24),
                      _buildItemsHeader(),
                      const SizedBox(height: 16),
                      _buildCartItems(),
                      const SizedBox(height: 24),
                      _buildDeliveryPriceInput(),
                      const SizedBox(height: 24),
                      _buildOrderNotes(),
                      const SizedBox(height: 24),
                      _buildSummary(),
                      const SizedBox(height: 16),
                      _buildDisclaimer(),
                      const SizedBox(height: 48),
                      _buildConfirmButton(),
                    ],
                  ),
                ),
      bottomNavigationBar: _buildBottomNav(context),
    );
  }

  Widget _buildEmptyCart() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.shopping_cart_outlined, size: 80, color: secondaryColor.withOpacity(0.5)),
          const SizedBox(height: 16),
          Text(
            'Your cart is empty',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: primaryColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Browse products to add them to your cart.',
            style: TextStyle(color: secondaryColor),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const MarketplaceScreen()),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Start Shopping', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildConfirmButton() {
    return ElevatedButton(
      onPressed: _checkoutOrder,
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF43A047),
        padding: const EdgeInsets.symmetric(vertical: 16),
        minimumSize: const Size(double.infinity, 56),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(30),
        ),
        elevation: 4,
        shadowColor: Colors.black.withOpacity(0.2),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          Icon(Icons.check_circle, color: Colors.white, size: 20),
          SizedBox(width: 8),
          Text(
            'Confirm Order',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: primaryContainer,
      elevation: 0,
      centerTitle: false,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.white),
        onPressed: () {
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MarketplaceScreen()));
        },
      ),
      title: const Text(
        'Order Details (Cart)',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 18,
          letterSpacing: -0.3,
        ),
      ),
      actions: [
        if (_currentOrder != null && _items.isNotEmpty)
          TextButton(
            onPressed: () {
              // Delete order or clear items logic could go here
            },
            style: TextButton.styleFrom(
              foregroundColor: Colors.white.withOpacity(0.7),
            ),
            child: const Text(
              'Clear all',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(
          color: const Color(0xFFACBAC4).withOpacity(0.3),
          height: 1,
        ),
      ),
    );
  }

  Widget _buildWholesalerInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: primaryContainer.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.warehouse, color: primaryContainer),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _wholesalerName,
                style: TextStyle(
                  color: primaryColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.location_on, size: 14, color: secondaryColor),
                  const SizedBox(width: 4),
                  Text(
                    'Order ID: ${_currentOrder?.orderCode ?? ""}',
                    style: TextStyle(color: secondaryColor, fontSize: 14),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildItemsHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            'Items (${_items.length})',
            style: TextStyle(
              color: primaryColor,
              fontWeight: FontWeight.w800,
              fontSize: 20,
              letterSpacing: -0.5,
            ),
          ),
          Text(
            'PRICE',
            style: TextStyle(
              color: secondaryColor,
              fontWeight: FontWeight.bold,
              fontSize: 12,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCartItems() {
    return Column(
      children: _items.map((item) {
        return Column(
          children: [
            _buildCartItemCard(item),
            const SizedBox(height: 16),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildCartItemCard(OrderItem item) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Product Image - use real image from DB when available
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: const Color(0xFFF9F9F9),
              borderRadius: BorderRadius.circular(8),
              image: DecorationImage(
                image: NetworkImage(
                  _productImages[item.productId] ?? 
                  'https://picsum.photos/seed/${item.productId}/100/100',
                ),
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 16),
          // Product Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.productName,
                            style: TextStyle(
                              color: primaryColor,
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                              height: 1.2,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${item.unitPrice.toStringAsFixed(0)} DA / Unit',
                            style: TextStyle(
                              color: secondaryColor,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${(item.unitPrice * item.quantity).toStringAsFixed(0)} DA',
                      style: TextStyle(
                        color: primaryColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        _buildQuantityButton(
                          icon: Icons.remove,
                          bgColor: surfaceContainer,
                          iconColor: primaryColor,
                          onTap: () => _updateQuantity(item, -1),
                        ),
                        SizedBox(
                          width: 32,
                          child: Text(
                            item.quantity.toString(),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: primaryColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        _buildQuantityButton(
                          icon: Icons.add,
                          bgColor: primaryContainer,
                          iconColor: Colors.white,
                          onTap: () => _updateQuantity(item, 1),
                        ),
                      ],
                    ),
                    InkWell(
                      onTap: () => _deleteItem(item.id),
                      child: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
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

  Widget _buildQuantityButton({
    required IconData icon,
    required Color bgColor,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
        child: Icon(icon, size: 16, color: iconColor),
      ),
    );
  }

  Widget _buildDeliveryPriceInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            'DELIVERY PRICE (DA)',
            style: TextStyle(
              color: secondaryColor,
              fontWeight: FontWeight.bold,
              fontSize: 12,
              letterSpacing: 1.2,
            ),
          ),
        ),
        TextField(
          controller: _deliveryPriceController,
          keyboardType: TextInputType.number,
          style: TextStyle(color: primaryColor, fontSize: 14),
          decoration: InputDecoration(
            hintText: 'Enter delivery price...',
            hintStyle: TextStyle(color: secondaryColor, fontSize: 14),
            fillColor: surfaceColor,
            filled: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.all(16),
            prefixIcon: Icon(Icons.local_shipping_outlined, color: secondaryColor),
          ),
        ),
      ],
    );
  }

  Widget _buildOrderNotes() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            'ORDER NOTES (OPTIONAL)',
            style: TextStyle(
              color: secondaryColor,
              fontWeight: FontWeight.bold,
              fontSize: 12,
              letterSpacing: 1.2,
            ),
          ),
        ),
        TextField(
          maxLines: 4,
          minLines: 3,
          style: TextStyle(color: primaryColor, fontSize: 14),
          decoration: InputDecoration(
            hintText: 'Any special instructions for the wholesaler...',
            hintStyle: TextStyle(color: secondaryColor, fontSize: 14),
            fillColor: surfaceColor,
            filled: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.all(16),
          ),
        ),
      ],
    );
  }

  Widget _buildSummary() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: primaryContainer.withOpacity(0.04),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Subtotal',
                style: TextStyle(
                  color: secondaryColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                '${_computeTotal().toStringAsFixed(0)} DA',
                style: TextStyle(
                  color: primaryColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Delivery Estimate',
                style: TextStyle(
                  color: secondaryColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F0DB),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  _getDeliveryPrice() > 0 ? '${_getDeliveryPrice().toStringAsFixed(0)} DA' : 'TO BE CONFIRMED',
                  style: TextStyle(
                    color: primaryColor,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(color: primaryColor.withOpacity(0.05), thickness: 1),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                'Total',
                style: TextStyle(
                  color: primaryColor,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
              Text(
                '${_computeTotal().toStringAsFixed(0)} DA',
                style: TextStyle(
                  color: primaryColor,
                  fontWeight: FontWeight.w900,
                  fontSize: 24,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDisclaimer() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.info_outline, size: 16, color: secondaryColor),
        const SizedBox(width: 8),
        Text(
          'Order goes directly to wholesaler for confirmation',
          style: TextStyle(
            color: secondaryColor,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildBottomNav(BuildContext context) {
    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: primaryContainer,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1A2138).withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(context, Icons.home, 'Home', isActive: false),
          _buildNavItem(context, Icons.receipt_long, 'Orders', isActive: false),
          _buildNavItem(context, Icons.shopping_cart, 'Cart', isActive: true),
          _buildNavItem(context, Icons.person, 'Profile', isActive: false),
        ],
      ),
    );
  }

  Widget _buildNavItem(
    BuildContext context,
    IconData icon,
    String label, {
    required bool isActive,
  }) {
    final color = isActive ? Colors.white : const Color(0xFFACBAC4);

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
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 4),
          Text(
            label.toUpperCase(),
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}
