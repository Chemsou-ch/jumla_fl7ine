import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:shared_models/src/product.dart';
import '../services/auth_service.dart';
import 'profile.dart';
import 'CartScreen.dart';
import 'orderScreen.dart';
import 'wholesalerProfileScreen.dart';

class MarketplaceScreen extends StatefulWidget {
  const MarketplaceScreen({super.key});

  @override
  State<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends State<MarketplaceScreen> {
  final AuthService _authService = AuthService();
  List<Map<String, dynamic>> _wholesalers = [];
  bool _isLoadingWholesalers = true;

  List<Product> _products = [];
  bool _isLoadingProducts = true;

  String? _userImageUrl;

  // Theme Colors
  final Color primary = const Color(0xFF1A2138);
  final Color primaryContainer = const Color(0xFF30364F);
  final Color secondary = const Color(0xFF536069);
  final Color surfaceLowest = const Color(0xFFFFFFFF);
  final Color outlineVariant = const Color(0xFFC7C6CE);
  final Color success = const Color(0xFF2E7D32);
  final Color tertiaryFixed = const Color(0xFFE4E4CF);

  @override
  void initState() {
    super.initState();
    _fetchWholesalers();
    _fetchProducts();
    _fetchUserProfile();
  }

  Future<void> _fetchUserProfile() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      final data = await Supabase.instance.client
          .from('profiles')
          .select('full_name, imageUrl')
          .eq('id', user.id)
          .maybeSingle();

      if (data != null && mounted) {
        setState(() {
          _userImageUrl = data['imageUrl'];
        });
      }
    } catch (e) {
      debugPrint('Error fetching user profile: $e');
    }
  }

  Future<void> _fetchProducts() async {
    try {
      final session = Supabase.instance.client.auth.currentSession;
      if (session == null) return;

      final accessToken = session.accessToken;
      final headers = {
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
      };

      final baseUrl = _authService.getBaseUrl();
      final res = await http.get(
        Uri.parse('$baseUrl/product?all=true&pageSize=100'),
        headers: headers,
      );

      if (res.statusCode == 200) {
        final List<dynamic> data = jsonDecode(res.body);
        if (mounted) {
          setState(() {
            _products = data.map((json) => Product.fromJson(json)).toList();
            _isLoadingProducts = false;
          });
        }
      } else {
        throw Exception('Failed to load products');
      }
    } catch (e) {
      debugPrint('Error fetching products: $e');
      if (mounted) {
        setState(() {
          _isLoadingProducts = false;
        });
      }
    }
  }

  Future<void> _fetchWholesalers() async {
    try {
      final response = await Supabase.instance.client
          .from('businesses')
          .select('id, store_name, wilaya, imageUrl')
          .limit(20);

      setState(() {
        _wholesalers = List<Map<String, dynamic>>.from(response);
        _isLoadingWholesalers = false;
      });
    } catch (e) {
      debugPrint('Error fetching wholesalers: $e');
      if (mounted) {
        setState(() {
          _isLoadingWholesalers = false;
        });
      }
    }
  }

  Future<void> _addToCart(WholesalerProductData product) async {
    try {
      final session = Supabase.instance.client.auth.currentSession;
      if (session == null) return;

      final accessToken = session.accessToken;
      final headers = {
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
      };
      final baseUrl = _authService.getBaseUrl();

      // Submit add to cart operation matching backend repository logic
      final addRes = await http.post(
        Uri.parse('$baseUrl/order/cart'),
        headers: headers,
        body: jsonEncode({
          'product_id': product.id,
          'wholesaler_id': product.wholesalerId,
          'product_name': product.title,
          'quantity': 1,
          'unit_price': product.rawPrice,
        }),
      );

      if (addRes.statusCode == 200 || addRes.statusCode == 201) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(addRes.statusCode == 200 ? 'Increased item quantity in cart!' : 'Added to cart successfully!'),
              backgroundColor: addRes.statusCode == 200 ? Colors.blue : Colors.green,
            ),
          );
        }
      } else {
        final err = jsonDecode(addRes.body)['error'] ?? 'Unknown error';
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(err), backgroundColor: Colors.red),
          );
        }
      }
    } catch (e) {
      debugPrint('Add to cart error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error adding item to cart.'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 768;

        return Scaffold(
          appBar: isDesktop ? null : _buildMobileAppBar(),
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isDesktop) _buildDesktopSidebar(),
              Expanded(
                child: _isLoadingProducts || _isLoadingWholesalers
                    ? Center(child: CircularProgressIndicator(color: primary))
                    : SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 24,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: 1280,
                            ), // max-w-7xl
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildSearchBar(),
                                const SizedBox(height: 32),
                                _buildPromoBanner(),
                                const SizedBox(height: 32),
                                _buildCategories(),
                                const SizedBox(height: 48),
                                ..._buildDynamicWholesalerSections(),
                              ],
                            ),
                          ),
                        ),
                      ),
              ),
            ],
          ),
          bottomNavigationBar: isDesktop ? null : _buildBottomNav(),
        );
      },
    );
  }

  List<Widget> _buildDynamicWholesalerSections() {
    List<Widget> sections = [];

    // Group products by wholesalerId
    final Map<String, List<Product>> productsMap = {};
    for (var p in _products) {
      if (p.wholesalerId.isNotEmpty) {
        if (!productsMap.containsKey(p.wholesalerId)) {
          productsMap[p.wholesalerId] = [];
        }
        productsMap[p.wholesalerId]!.add(p);
      }
    }

    for (var w in _wholesalers) {
      String id = w['id'];
      String storeName = w['store_name'] ?? 'Unknown Store';
      String wilaya = w['wilaya'] ?? 'Unknown Location';
      String? imageUrl = w['imageUrl'];

      List<Product> storeProducts = productsMap[id] ?? [];
      if (storeProducts.isNotEmpty) {
        sections.add(
          _buildWholesalerSection(
            wholesalerId: id,
            storeName: storeName,
            location: wilaya,
            imageUrl: imageUrl,
            products: storeProducts
                .map(
                  (p) => WholesalerProductData(
                    id: p.id,
                    wholesalerId: p.wholesalerId,
                    title: p.name,
                    price: '${p.price.toStringAsFixed(0)} DA',
                    rawPrice: p.price,
                    imageUrl:
                        p.imageUrl ??
                        'https://picsum.photos/seed/${p.id}/200/200',
                    isNew:
                        p.createdAt != null &&
                        DateTime.now().difference(p.createdAt!).inDays < 7,
                  ),
                )
                .toList(),
          ),
        );
        sections.add(const SizedBox(height: 48));
      }
    }

    if (sections.isEmpty) {
      sections.add(
        Center(
          child: Text(
            "No products available from wholesalers.",
            style: TextStyle(color: secondary),
          ),
        ),
      );
    }
    return sections;
  }

  PreferredSizeWidget _buildMobileAppBar() {
    return AppBar(
      backgroundColor: primaryContainer,
      elevation: 0,
      centerTitle: true,
      leading: IconButton(
        icon: const Icon(Icons.menu, color: Color(0xFFACBAC4)),
        onPressed: () {},
      ),
      title: const Text(
        'JUMLA',
        style: TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w600,
          letterSpacing: 2.0,
        ),
      ),
      actions: [
        Stack(
          alignment: Alignment.center,
          children: [
            IconButton(
              icon: const Icon(
                Icons.notifications_none,
                color: Color(0xFFACBAC4),
              ),
              onPressed: () {},
            ),
            Positioned(
              top: 12,
              right: 12,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: const Color(0xFFBA1A1A), // error
                  shape: BoxShape.circle,
                  border: Border.all(color: primaryContainer, width: 2),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(width: 8),
        Padding(
          padding: const EdgeInsets.only(right: 16.0),
          child: GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const BusinessProfileScreen()),
              );
            },
            child: CircleAvatar(
              radius: 16,
              backgroundColor: Colors.white24,
              backgroundImage: _userImageUrl != null
                  ? NetworkImage(_userImageUrl!)
                  : null,
              child: _userImageUrl == null
                  ? const Icon(Icons.person, size: 20, color: Colors.white)
                  : null,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDesktopSidebar() {
    return Container(
      width: 256, // w-64
      color: surfaceLowest,
      decoration: BoxDecoration(
        border: Border(
          right: BorderSide(color: const Color(0xFFE8E8E8), width: 1),
        ),
      ),
      padding: const EdgeInsets.only(top: 24, left: 16, right: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 16, bottom: 40),
            child: Text(
              'JUMLA',
              style: TextStyle(
                color: Color(0xFF1A2138),
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
          ),
          _buildSidebarItem(Icons.home, 'Home', isActive: true),
          _buildSidebarItem(Icons.receipt_long, 'Orders'),
          _buildSidebarItem(Icons.inventory_2, 'Inventory'),
          _buildSidebarItem(Icons.person, 'Profile'),
        ],
      ),
    );
  }

  Widget _buildSidebarItem(
    IconData icon,
    String label, {
    bool isActive = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isActive ? primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListTile(
        leading: Icon(icon, color: isActive ? Colors.white : secondary),
        title: Text(
          label,
          style: TextStyle(
            color: isActive ? Colors.white : secondary,
            fontWeight: FontWeight.w500,
          ),
        ),
        onTap: () {},
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        hoverColor: const Color(0xFFE2E2E2),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: surfaceLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: outlineVariant.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(Icons.search, color: secondary),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search products, wholesalers, or categories...',
                hintStyle: TextStyle(color: secondary, fontSize: 14),
                border: InputBorder.none,
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.tune, color: secondary),
            onPressed: () {},
            splashRadius: 24,
          ),
        ],
      ),
    );
  }

  Widget _buildPromoBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      constraints: const BoxConstraints(minHeight: 160),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF30364F), Color(0xFF1A2138)],
        ),
        borderRadius: BorderRadius.circular(24),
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
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: success,
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text(
              'DEALS TODAY',
              style: TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Up to 25% off Food & Grocery',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: primary,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            ),
            child: const Text(
              'Shop Now',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategories() {
    final categories = [
      'All',
      'Food & Grocery',
      'Electronics',
      'Cleaning',
      'Beverages',
    ];

    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (context, index) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final isSelected = index == 0;
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isSelected ? primary : surfaceLowest,
              borderRadius: BorderRadius.circular(20),
              border: isSelected
                  ? null
                  : Border.all(color: const Color(0xFFE8E8E8)),
            ),
            child: Text(
              categories[index],
              style: TextStyle(
                color: isSelected ? Colors.white : secondary,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildWholesalerSection({
    required String wholesalerId,
    required String storeName,
    required String location,
    String? imageUrl,
    required List<WholesalerProductData> products,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD6E4EF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.storefront, color: Color(0xFF59666F)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                storeName,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: primary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: success,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(Icons.location_on, size: 14, color: secondary),
                            const SizedBox(width: 4),
                            Text(
                              location,
                              style: TextStyle(color: secondary, fontSize: 12),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => WholesalerProfilePage(
                      wholesalerId: wholesalerId,
                      storeName: storeName,
                      location: location,
                      imageUrl: imageUrl,
                      products: products,
                      onAddToCart: _addToCart,
                    ),
                  ),
                );
              },
              child: Text(
                'All',
                style: TextStyle(color: primary, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 220,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: products.length,
            separatorBuilder: (context, index) => const SizedBox(width: 16),
            itemBuilder: (context, index) {
              return _buildProductCard(products[index]);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildProductCard(WholesalerProductData product) {
    return Container(
      width: 140,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: surfaceLowest,
        borderRadius: BorderRadius.circular(16),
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
          Stack(
            children: [
              Container(
                height: 96,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E2E2),
                  borderRadius: BorderRadius.circular(12),
                  image: DecorationImage(
                    image: NetworkImage(product.imageUrl),
                    fit: BoxFit.cover,
                    colorFilter: ColorFilter.mode(
                      Colors.black.withOpacity(0.05),
                      BlendMode.darken,
                    ),
                  ),
                ),
              ),
              if (product.isNew)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: tertiaryFixed,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'NEW',
                      style: TextStyle(
                        color: Color(0xFF1B1D10),
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Text(
              product.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: primary,
                fontSize: 14,
                fontWeight: FontWeight.w500,
                height: 1.2,
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.only(right: 4.0),
                  child: Text(
                    product.price,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              InkWell(
                onTap: () => _addToCart(product),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9F9F9),
                    border: Border.all(color: outlineVariant.withOpacity(0.3)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.add, size: 18, color: primary),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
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
          _buildBottomNavItem(
            Icons.home,
            'Home',
            isActive: true,
            target: const MarketplaceScreen(),
          ),
          _buildBottomNavItem(
            Icons.receipt_long,
            'Orders',
            target: const OrderHistoryScreen(),
          ),
          _buildBottomNavItem(
            Icons.shopping_cart,
            'Cart',
            target: const OrderDetailsScreen(),
          ),
          _buildBottomNavItem(
            Icons.person,
            'Profile',
            target: const BusinessProfileScreen(),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavItem(
    IconData icon,
    String label, {
    bool isActive = false,
    Widget? target,
  }) {
    return InkWell(
      onTap: () {
        if (!isActive && target != null) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => target),
          );
        }
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: isActive
                  ? Colors.white.withOpacity(0.05)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Icon(
                  icon,
                  color: isActive ? Colors.white : const Color(0xFFACBAC4),
                  size: 24,
                ),
                const SizedBox(height: 4),
                Text(
                  label.toUpperCase(),
                  style: TextStyle(
                    color: isActive ? Colors.white : const Color(0xFFACBAC4),
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class WholesalerProductData {
  final String id;
  final String wholesalerId;
  final String title;
  final String price;
  final double rawPrice;
  final String imageUrl;
  final bool isNew;

  WholesalerProductData({
    required this.id,
    required this.wholesalerId,
    required this.title,
    required this.price,
    required this.rawPrice,
    required this.imageUrl,
    this.isNew = false,
  });
}
