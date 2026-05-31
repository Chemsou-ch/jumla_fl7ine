import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/auth_service.dart';
import '../services/app_routes.dart';
import '../services/navigation_utils.dart';
import 'orderScreen.dart';
import 'productCreateScreen.dart';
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
  double _totalEarnings = 0.0;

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

      debugPrint('Profile: user=${user?.id}, session=${session != null}');

      if (user == null || session == null) {
        debugPrint('Profile: No active session. Redirecting to login.');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Session expired, please login again.')),
          );
          Navigator.of(context).pushNamedAndRemoveUntil(
            AppRoutes.login,
            (route) => false,
          );
        }
        return;
      }

      final userId = user.id;
      debugPrint('Profile: Fetching for userId=$userId');

      // 1. Fetch Stats
      try {
        final baseUrl = _authService.getBaseUrl();
        final headers = {
          'Authorization': 'Bearer ${session.accessToken}',
          'Content-Type': 'application/json',
        };
        final oRes = await http.get(Uri.parse('$baseUrl/order/stats'), headers: headers);
        if (oRes.statusCode == 200) {
          final stats = jsonDecode(oRes.body);
          _totalOrders = (stats['totalOrders'] as num?)?.toInt() ?? 0;
          _totalEarnings = (stats['totalEarnings'] as num?)?.toDouble() ?? 0.0;
        }
      } catch (e) {
        debugPrint('Error fetching stats for profile: $e');
      }

      // ── Try backend API first ──────────────────────────────────────
      try {
        final String url = '${_authService.getBaseUrl()}/profile';
        debugPrint('Profile: GET $url');
        final response = await http.get(
          Uri.parse(url),
          headers: {
            'Authorization': 'Bearer ${session.accessToken}',
            'Content-Type': 'application/json',
          },
        );

        debugPrint('Profile: API status=${response.statusCode}');
        debugPrint('Profile: API body=${response.body}');

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body) as Map<String, dynamic>;
          if (mounted) {
            setState(() {
              _profileData = data;
              _isLoading = false;
            });
          }
          return; // Success — done
        }

        debugPrint('Profile: API returned ${response.statusCode}, falling back to direct Supabase query.');
      } catch (apiErr) {
        debugPrint('Profile: API unreachable ($apiErr), falling back to direct Supabase query.');
      }

      // ── Fallback: query Supabase directly ──────────────────────────
      try {
        final data = await Supabase.instance.client
            .from('profiles')
            .select()
            .eq('id', userId)
            .maybeSingle();

        debugPrint('Profile: Supabase direct query result=$data');

        if (data != null && mounted) {
          setState(() {
            _profileData = data;
            _isLoading = false;
          });
          return;
        }

        // Profile row doesn't exist yet — show friendly message
        if (mounted) {
          setState(() {
            _error = 'Your profile has not been set up yet.';
            _isLoading = false;
          });
        }
      } catch (dbErr) {
        debugPrint('Profile: Direct Supabase query also failed: $dbErr');
        if (mounted) {
          setState(() {
            _error = 'Could not load profile. Please try again later.';
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      debugPrint('Profile: Unexpected error: $e');
      if (mounted) {
        setState(() {
          _error = 'An unexpected error occurred: $e';
          _isLoading = false;
        });
      }
    }
  }


  // --- COLOR PALETTE ---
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
        body: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.redAccent),
              const SizedBox(height: 24),
              Text(
                'Oops! Something went wrong',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primary),
              ),
              const SizedBox(height: 8),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: secondary),
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: _fetchProfileData,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry Loading'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildQuickActions(),
                    const SizedBox(height: 32),
                    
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
      centerTitle: false,
      titleSpacing: 0,
      leading: IconButton(
        icon: const Icon(Icons.menu, color: Colors.white),
        onPressed: () {},
      ),
      title: const Text(
        'Business Profile',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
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
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildHeroAndStats() {
    final String storeName = _profileData?['store_name'] ?? _profileData?['full_name'] ?? 'Business Name';
    final String wilaya = _profileData?['wilaya'] ?? 'Unknown Location';
    final String role = (_profileData?['role'] ?? 'USER').toString().toUpperCase();
    final String? imageUrl = _profileData?['imageUrl'] ?? _profileData?['avatarUrl'];

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Container(
          height: 260,
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF30364F), Color(0xFF1565C0)],
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Avatar
              Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withOpacity(0.3), width: 2),
                  image: imageUrl != null
                      ? DecorationImage(image: NetworkImage(imageUrl), fit: BoxFit.cover)
                      : null,
                ),
                alignment: Alignment.center,
                child: imageUrl == null
                    ? Text(
                        storeName.isNotEmpty ? storeName[0].toUpperCase() : 'B',
                        style: const TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      )
                    : null,
              ),
              const SizedBox(height: 16),
              
              Text(
                storeName,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -0.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.location_on, size: 14, color: Colors.white.withOpacity(0.8)),
                  const SizedBox(width: 4),
                  Text(
                    wilaya,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.8),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              
              // Role Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: accentLemon,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  role,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                    color: primaryContainer,
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
        
        // Floating Stats Card
        Positioned(
          bottom: -40,
          left: 16,
          right: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem('Orders', '$_totalOrders'),
                _buildStatVerticalDivider(),
                _buildStatItem('Earnings', '${(_totalEarnings / 1000).toStringAsFixed(1)}k'),
                _buildStatVerticalDivider(),
                _buildStatItem('Rating', _profileData?['rating']?.toString() ?? '5.0'),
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
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: primary),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: secondary, letterSpacing: 0.5),
        ),
      ],
    );
  }

  Widget _buildStatVerticalDivider() {
    return Container(height: 30, width: 1, color: outlineVariant.withOpacity(0.5));
  }

  Widget _buildQuickActions() {
    return const SizedBox(height: 60); // Space for floating card
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: secondary, letterSpacing: 1.5),
      ),
    );
  }

  Widget _buildBusinessInfo() {
    final String email = Supabase.instance.client.auth.currentUser?.email ?? 'No Email';
    final String phone = _profileData?['phone_number'] ?? 'Not provided';
    final String category = _profileData?['category'] ?? 'Not set';
    final String address = _profileData?['full_address'] ?? 'Not provided';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: outlineVariant.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          _buildInfoTile(Icons.email_outlined, 'Email Address', email),
          _buildInfoDivider(),
          _buildInfoTile(Icons.phone_outlined, 'Phone Number', phone),
          _buildInfoDivider(),
          _buildInfoTile(Icons.category_outlined, 'Business Category', category),
          _buildInfoDivider(),
          _buildInfoTile(Icons.map_outlined, 'Full Address', address),
        ],
      ),
    );
  }

  Widget _buildInfoTile(IconData icon, String title, String value) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(8)),
        child: Icon(icon, size: 20, color: primary),
      ),
      title: Text(title, style: const TextStyle(fontSize: 12, color: secondary)),
      subtitle: Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: primary)),
    );
  }

  Widget _buildInfoDivider() {
    return Divider(height: 1, indent: 70, color: outlineVariant.withOpacity(0.3));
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
          _buildSettingsTile(Icons.notifications_none, 'Notifications'),
          _buildInfoDivider(),
          _buildSettingsTile(Icons.privacy_tip_outlined, 'Privacy Policy', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacyPolicyPage()))),
          _buildInfoDivider(),
          _buildSettingsTile(Icons.help_outline, 'Support Center', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportCenterPage()))),
        ],
      ),
    );
  }

  Widget _buildSettingsTile(IconData icon, String title, {VoidCallback? onTap}) {
    return ListTile(
      leading: Icon(icon, size: 22, color: primary),
      title: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
      trailing: const Icon(Icons.chevron_right, size: 20, color: outlineVariant),
      onTap: onTap ?? () {},
    );
  }

  Widget _buildLogoutSection() {
    return InkWell(
      onTap: () => _authService.signOut(context),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: errorContainer.withOpacity(0.3),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: errorContainer),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.logout, color: onErrorContainer, size: 20),
            SizedBox(width: 12),
            Text(
              'Logout Account',
              style: TextStyle(
                color: onErrorContainer,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNav() {
    final role = _profileData?['role']?.toString().toLowerCase();
    final isWholesaler = role == 'wholesaler';

    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: primaryContainer,
        border: Border(top: BorderSide(color: navIconInactive.withOpacity(0.3))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(
            Icons.dashboard,
            isWholesaler ? 'Dashboard' : 'Home',
            onTap: () {
              if (role != null) {
                RoleNavigation.navigateToHome(context, role);
              }
            },
          ),
          _buildNavItem(
            Icons.shopping_cart,
            'Orders',
            onTap: () {
              if (isWholesaler) {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const IncomingOrdersScreen()),
                );
              }
            },
          ),
          _buildNavItem(
            isWholesaler ? Icons.add_circle : Icons.inventory_2,
            isWholesaler ? 'Add Product' : 'Products',
            onTap: () {
              if (isWholesaler) {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const AddNewProductScreen()),
                );
              }
            },
          ),
          _buildNavItem(Icons.person, 'Profile', isActive: true),
        ],
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label,
      {bool isActive = false, VoidCallback? onTap}) {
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