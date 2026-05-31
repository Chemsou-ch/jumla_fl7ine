import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/auth_service.dart';
import 'home.dart';
import 'orderScreen.dart';
import 'CartScreen.dart';
import 'modifyProfileScreen.dart';
import '../PrivacyPolicyPage.dart';
import '../SupportCenterPage.dart';

class BusinessProfileScreen extends StatefulWidget {
  const BusinessProfileScreen({super.key});

  @override
  State<BusinessProfileScreen> createState() => _BusinessProfileScreenState();
}

class _BusinessProfileScreenState extends State<BusinessProfileScreen> {
  final AuthService _authService = AuthService();
  Map<String, dynamic>? _profileData;
  bool _isLoading = true;
  String? _error;
  int _totalOrders = 0;
  double _totalSpent = 0.0;

  @override
  void initState() {
    super.initState();
    _fetchProfileData();
  }

  Future<void> _fetchProfileData() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final user = Supabase.instance.client.auth.currentUser;
      final session = Supabase.instance.client.auth.currentSession;

      if (user == null || session == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Session expired, please login again.'),
            ),
          );
          Navigator.of(context).pushReplacementNamed('/login');
        }
        return;
      }

      final userId = user.id;

      // 1. Fetch Stats for Retailer
      try {
        final baseUrl = _authService.getBaseUrl();
        final headers = {
          'Authorization': 'Bearer ${session.accessToken}',
          'Content-Type': 'application/json',
        };

        final res = await http.get(
          Uri.parse('$baseUrl/order/stats'),
          headers: headers,
        );
        if (res.statusCode == 200) {
          final Map<String, dynamic> stats = jsonDecode(res.body);
          _totalOrders = (stats['totalOrders'] as num?)?.toInt() ?? 0;
          _totalSpent = (stats['totalSpend'] as num?)?.toDouble() ?? 0.0;
        }
      } catch (e) {
        debugPrint('Error fetching retail stats: $e');
      }

      // Try backend API first
      try {
        final String url = '${_authService.getBaseUrl()}/profile';
        final response = await http.get(
          Uri.parse(url),
          headers: {
            'Authorization': 'Bearer ${session.accessToken}',
            'Content-Type': 'application/json',
          },
        );

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body) as Map<String, dynamic>;
          if (mounted) {
            setState(() {
              _profileData = data;
              _isLoading = false;
            });
          }
          return;
        }
      } catch (apiErr) {
        debugPrint('Profile: API unreachable ($apiErr)');
      }

      // Fallback: query Supabase directly
      final data = await Supabase.instance.client
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();

      if (data != null && mounted) {
        setState(() {
          _profileData = data;
          _isLoading = false;
        });
        return;
      }

      if (mounted) {
        setState(() {
          _error = 'Your profile has not been set up yet.';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'An unexpected error occurred: $e';
          _isLoading = false;
        });
      }
    }
  }

  static const Color primary = Color(0xFF1a2138);
  static const Color primaryContainer = Color(0xFF30364f);
  static const Color secondary = Color(0xFF536069);
  static const Color surface = Color(0xFFf9f9f9);
  static const Color accentLemon = Color(0xFFF0F0DB);
  static const Color outlineVariant = Color(0xFFc7c6ce);
  static const Color errorContainer = Color(0xFFffdad6);
  static const Color onErrorContainer = Color(0xFF93000a);
  static const Color navIconInactive = Color(0xFFACBAC4);

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: primaryContainer)),
      );
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(backgroundColor: primaryContainer, elevation: 0),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline,
                size: 64,
                color: Colors.redAccent,
              ),
              const SizedBox(height: 24),
              Text(
                'Oops!',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: primary,
                ),
              ),
              Text(_error!),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _fetchProfileData,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: _buildAppBar(),
      body: RefreshIndicator(
        onRefresh: _fetchProfileData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeroAndStats(),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Column(
                  children: [
                    const SizedBox(height: 60),
                    _buildSectionHeader('Business Information'),
                    _buildBusinessInfo(),
                    const SizedBox(height: 32),
                    _buildSectionHeader('Account Settings'),
                    _buildSettingsSection(),
                    const SizedBox(height: 32),
                    _buildLogoutSection(),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: primaryContainer,
      elevation: 0,
      title: const Text(
        'Retailer Profile',
        style: TextStyle(color: Colors.white),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.edit, color: Colors.white),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const EditProfileScreen()),
            );
          },
        ),
      ],
    );
  }

  Widget _buildHeroAndStats() {
    final String storeName = _profileData?['store_name'] ?? 'Retailer Name';
    final String wilaya = _profileData?['wilaya'] ?? 'Location';
    final String? imageUrl = _profileData?['imageUrl'];

    return Stack(
      alignment: Alignment.topCenter,
      clipBehavior: Clip.none,
      children: [
        Container(
          height: 260,
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF30364F), Color(0xFF1565C0)],
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 56,
                backgroundColor: Colors.white24,
                backgroundImage: imageUrl != null
                    ? NetworkImage(imageUrl)
                    : null,
                child: imageUrl == null
                    ? const Icon(Icons.person, size: 48, color: Colors.white)
                    : null,
              ),
              const SizedBox(height: 16),
              Text(
                storeName,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Text(wilaya, style: const TextStyle(color: Colors.white70)),
            ],
          ),
        ),
        Positioned(
          bottom: -40,
          left: 16,
          right: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem('Orders', '$_totalOrders'),
                _buildStatItem(
                  'Spent',
                  '${(_totalSpent / 1000).toStringAsFixed(1)}k DA',
                ),
                _buildStatItem(
                  'Rating',
                  '${_profileData?['rating']?.toString() ?? '5.0'}',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: primary,
          ),
        ),
        Text(label, style: const TextStyle(fontSize: 11, color: secondary)),
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Text(
          title.toUpperCase(),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: secondary,
          ),
        ),
      ),
    );
  }

  Widget _buildBusinessInfo() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: outlineVariant.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          _buildInfoTile(
            Icons.email,
            'Email',
            Supabase.instance.client.auth.currentUser?.email ?? '',
          ),
          _buildInfoTile(
            Icons.phone,
            'Phone',
            _profileData?['phone_number'] ?? '',
          ),
          _buildInfoTile(
            Icons.map,
            'Address',
            _profileData?['full_address'] ?? '',
          ),
        ],
      ),
    );
  }

  Widget _buildInfoTile(IconData icon, String title, String value) {
    return ListTile(
      leading: Icon(icon, color: primary),
      title: Text(
        title,
        style: const TextStyle(fontSize: 12, color: secondary),
      ),
      subtitle: Text(
        value,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildSettingsSection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: outlineVariant.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.notifications),
            title: const Text('Notifications'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {},
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Privacy Policy'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PrivacyPolicyPage()),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.help_outline),
            title: const Text('Support Center'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SupportCenterPage()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogoutSection() {
    return ElevatedButton(
      onPressed: () => _authService.signOut(context),
      style: ElevatedButton.styleFrom(
        backgroundColor: errorContainer,
        foregroundColor: onErrorContainer,
        minimumSize: const Size(double.infinity, 50),
      ),
      child: const Text('Logout'),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      height: 64,
      decoration: const BoxDecoration(
        color: primaryContainer,
        border: Border(top: BorderSide(color: Colors.white10)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(
            Icons.home,
            'Home',
            onTap: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const MarketplaceScreen()),
            ),
          ),
          _buildNavItem(
            Icons.receipt_long,
            'Orders',
            onTap: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const OrderHistoryScreen()),
            ),
          ),
          _buildNavItem(
            Icons.shopping_cart,
            'Cart',
            onTap: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const OrderDetailsScreen()),
            ),
          ),
          _buildNavItem(Icons.person, 'Profile', isActive: true),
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
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
