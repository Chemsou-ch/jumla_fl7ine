import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_models/src/product.dart';
import 'profile.dart';
import '../services/auth_service.dart';
import 'productCreateScreen.dart';
import 'orderScreen.dart';
import 'editProductScreen.dart';

void main() {
  runApp(const JumlaApp());
}

class JumlaApp extends StatelessWidget {
  const JumlaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Jumla B2B',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Inter',
        scaffoldBackgroundColor: const Color(
          0xFFFFFFFF,
        ), // surface-container-lowest
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1a2138), // primary
        ),
      ),
      home: const DashboardScreen(),
    );
  }
}

// --- COLOR PALETTE (From your Tailwind config) ---
const Color primaryColor = Color(0xFF1a2138);
const Color primaryContainer = Color(0xFF30364f);
const Color successDeep = Color(0xFF2E7D32);
const Color revenueBlue = Color(0xFF1565C0);
const Color lemonColor = Color(0xFFF0F0DB);
const Color surfaceColor = Color(0xFFf9f9f9);
const Color secondaryText = Color(0xFF536069);
const Color errorColor = Color(0xFFba1a1a);
const Color errorContainer = Color(0xFFffdad6);
const Color navIconInactive = Color(0xFFACBAC4);

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final AuthService _authService = AuthService();
  bool _isLoading = true;
  int _totalProducts = 0;
  int _todayOrders = 0;
  double _revenueToday = 0.0;
  String _wholesalerName = 'Wholesaler';
  String? _userImageUrl;
  List<Product> _products = [];

  @override
  void initState() {
    super.initState();
    _fetchDashboardStats();
  }

  Future<void> _fetchDashboardStats() async {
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

      // 1. Fetch Total Products (backend route — works fine)
      try {
        final productsRes = await http
            .get(Uri.parse('$baseUrl/product/total'), headers: headers)
            .timeout(const Duration(seconds: 10));
        if (productsRes.statusCode == 200) {
          _totalProducts = jsonDecode(productsRes.body)['total'] ?? 0;
        }
      } catch (e) {
        debugPrint('Error fetching total products: $e');
      }

      // 2. Fetch Today's Orders
      try {
        final ordersRes = await http
            .get(Uri.parse('$baseUrl/order/total'), headers: headers)
            .timeout(const Duration(seconds: 10));
        if (ordersRes.statusCode == 200) {
          _todayOrders = jsonDecode(ordersRes.body)['total'] ?? 0;
        }
      } catch (e) {
        debugPrint('Error fetching today orders: $e');
      }

      // 3. Fetch Revenue Today
      try {
        final revenueRes = await http
            .get(Uri.parse('$baseUrl/order/revenue'), headers: headers)
            .timeout(const Duration(seconds: 10));
        if (revenueRes.statusCode == 200) {
          final data = jsonDecode(revenueRes.body);
          _revenueToday = (data['revenue'] as num?)?.toDouble() ?? 0.0;
        }
      } catch (e) {
        debugPrint('Error fetching revenue: $e');
      }

      // 3. Fetch User Profile for Name and Image
      try {
        final profile = await Supabase.instance.client
            .from('profiles')
            .select('full_name, avatarUrl')
            .eq('id', session.user.id)
            .maybeSingle();
        if (profile != null) {
          _wholesalerName = profile['full_name'] ?? 'Wholesaler';
          _userImageUrl = profile['avatarUrl'];
        }

        // Fallback: If no avatar check business image
        if (_userImageUrl == null) {
          final business = await Supabase.instance.client
              .from('businesses')
              .select('imageUrl')
              .eq('id', session.user.id)
              .maybeSingle();
          if (business != null) {
            _userImageUrl = business['imageUrl'];
          }
        }
      } catch (e) {
        debugPrint('Error fetching user profile info: $e');
      }

      // 4. Fetch Products
      try {
        final productsResFetch = await http
            .get(Uri.parse('$baseUrl/product?pageSize=20'), headers: headers)
            .timeout(const Duration(seconds: 10));
        if (productsResFetch.statusCode == 200) {
          final List<dynamic> data = jsonDecode(productsResFetch.body);
          _products = data.map((json) => Product.fromJson(json)).toList();
        } else {
          debugPrint(
            'Failed to fetch products: ${productsResFetch.statusCode} ${productsResFetch.body}',
          );
        }
      } catch (e) {
        debugPrint('Error fetching products list: $e');
      }
    } catch (e) {
      debugPrint('General error in _fetchDashboardStats: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _deleteProduct(String id) async {
    try {
      final session = Supabase.instance.client.auth.currentSession;
      if (session == null) return;

      final accessToken = session.accessToken;
      final headers = {
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
      };

      final baseUrl = _authService.getBaseUrl();
      final res = await http.delete(
        Uri.parse('$baseUrl/product?id=$id'),
        headers: headers,
      );

      if (res.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Product deleted successfully'),
              backgroundColor: successDeep,
            ),
          );
          _fetchDashboardStats();
        }
      } else {
        throw Exception('Failed to delete product');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting product: $e'),
            backgroundColor: errorColor,
          ),
        );
      }
    }
  }

  Future<void> _showDeleteConfirmation(String id, String name) async {
    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Product'),
        content: Text('Are you sure you want to delete "$name"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteProduct(id);
            },
            style: TextButton.styleFrom(foregroundColor: errorColor),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: primaryColor))
          : RefreshIndicator(
              onRefresh: _fetchDashboardStats,
              color: primaryColor,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Stats Section
                    _buildStatsRow(),
                    const SizedBox(height: 32),

                    // Section Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'All Products',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: primaryColor,
                            letterSpacing: -0.5,
                          ),
                        ),
                        TextButton(
                          onPressed: () {},
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Row(
                            children: [
                              Text(
                                'View All',
                                style: TextStyle(
                                  color: primaryColor,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              SizedBox(width: 4),
                              Icon(
                                Icons.arrow_forward,
                                size: 16,
                                color: primaryColor,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Product List
                    if (_products.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 32.0),
                          child: Text(
                            'No products found',
                            style: TextStyle(color: secondaryText),
                          ),
                        ),
                      )
                    else
                      ..._products.map(
                        (product) => _buildProductItem(
                          id: product.id,
                          title: product.name,
                          stock: product.quantity,
                          price: '${product.price.toStringAsFixed(0)} DA',
                          imageUrl:
                              product.imageUrl ??
                              'https://picsum.photos/seed/${product.id}/100',
                          isLowStock: product.quantity < 10,
                        ),
                      ),
                  ],
                ),
              ),
            ),
      bottomNavigationBar: _buildBottomNav(context),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: primaryContainer,
      elevation: 0,
      titleSpacing: 24,
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const Icon(Icons.menu, color: Colors.white),
              const SizedBox(width: 16),
              const Text(
                'Jumla',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          Row(
            children: [
              Text(
                'Hello, $_wholesalerName 👋',
                style: const TextStyle(fontSize: 12, color: Colors.white70),
              ),
              const SizedBox(width: 12),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withOpacity(0.2),
                    width: 2,
                  ),
                  image: DecorationImage(
                    image: _userImageUrl != null
                        ? NetworkImage(_userImageUrl!)
                        : const NetworkImage('https://i.pravatar.cc/100'),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow() {
    return Column(
      children: [
        _buildStatCard(
          color: primaryContainer,
          icon: Icons.inventory_2_outlined,
          badgeText: 'LIVE',
          badgeBg: lemonColor,
          badgeColor: primaryColor,
          value: _totalProducts.toString(),
          label: 'Products',
        ),
        const SizedBox(height: 24),
        _buildStatCard(
          color: successDeep,
          icon: Icons.receipt_long,
          badgeText: 'NEW',
          badgeBg: Colors.white.withOpacity(0.2),
          badgeColor: Colors.white,
          value: _todayOrders.toString(),
          label: "Today's Orders",
        ),
        const SizedBox(height: 24),
        _buildStatCard(
          color: revenueBlue,
          icon: Icons.monetization_on_outlined,
          badgeText: null,
          badgeBg: Colors.transparent,
          badgeColor: Colors.transparent,
          value: _revenueToday.toStringAsFixed(0),
          valueSuffix: 'DA',
          label: 'Revenue Today',
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required Color color,
    required IconData icon,
    String? badgeText,
    required Color badgeBg,
    required Color badgeColor,
    required String value,
    String? valueSuffix,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: Colors.white),
              ),
              if (badgeText != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    badgeText,
                    style: TextStyle(
                      color: badgeColor,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -0.5,
                ),
              ),
              if (valueSuffix != null) ...[
                const SizedBox(width: 4),
                Text(
                  valueSuffix,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Colors.white70,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductItem({
    required String id,
    required String title,
    required int stock,
    required String price,
    required String imageUrl,
    bool isLowStock = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  imageUrl,
                  width: 64,
                  height: 64,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          'Stock: ',
                          style: TextStyle(color: secondaryText, fontSize: 14),
                        ),
                        Text(
                          stock.toString(),
                          style: TextStyle(
                            color: isLowStock ? errorColor : primaryColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        if (isLowStock) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: errorContainer.withOpacity(0.5),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'LOW STOCK',
                              style: TextStyle(
                                fontSize: 10,
                                color: errorColor,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                price,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: primaryColor,
                ),
              ),
              Row(
                children: [
                  _buildActionButton(
                    Icons.edit,
                    lemonColor,
                    primaryColor,
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => EditProductPage(
                            product: _products.firstWhere((p) => p.id == id),
                          ),
                        ),
                      ).then((_) {
                        _fetchDashboardStats();
                      });
                    },
                  ),
                  const SizedBox(width: 8),
                  _buildActionButton(
                    Icons.delete,
                    errorContainer,
                    errorColor,
                    onPressed: () {
                      _showDeleteConfirmation(id, title);
                    },
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(
    IconData icon,
    Color bgColor,
    Color iconColor, {
    required VoidCallback onPressed,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: IconButton(
        icon: Icon(icon, size: 20, color: iconColor),
        onPressed: onPressed,
        constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
        padding: EdgeInsets.zero,
      ),
    );
  }

  Widget _buildBottomNav(BuildContext context) {
    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: primaryContainer,
        border: Border(
          top: BorderSide(color: navIconInactive.withOpacity(0.3)),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(Icons.dashboard, 'Dashboard', isActive: true),
          _buildNavItem(
            Icons.shopping_cart,
            'Orders',
            onTap: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const IncomingOrdersScreen()),
              );
            },
          ),
          _buildNavItem(
            Icons.add_circle,
            'Add Product',
            onTap: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const AddNewProductScreen()),
              );
            },
          ),
          _buildNavItem(
            Icons.person,
            'Profile',
            onTap: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => const BusinessProfileScreen(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(
    IconData icon,
    String label, {
    bool isActive = false,
    VoidCallback? onTap,
  }) {
    final color = isActive ? Colors.white : navIconInactive;
    return InkWell(
      onTap: onTap,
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
