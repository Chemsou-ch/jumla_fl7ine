import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/auth_service.dart';
import '../services/app_routes.dart';
import 'home.dart';
import 'myJobsScreen.dart';
import 'deliveryHistoryScreen.dart';
import '../PrivacyPolicyPage.dart';
import '../SupportCenterPage.dart';

class DriverProfileScreen extends StatefulWidget {
  const DriverProfileScreen({super.key});

  @override
  State<DriverProfileScreen> createState() => _DriverProfileScreenState();
}

class _DriverProfileScreenState extends State<DriverProfileScreen> {
  final AuthService _authService = AuthService();
  Map<String, dynamic>? _profileData;
  bool _isLoading = true;
  int _totalShipments = 0;
  int _totalEarnings = 0;

  @override
  void initState() {
    super.initState();
    _fetchProfileData();
  }

  Future<void> _fetchProfileData() async {
    try {
      setState(() {
        _isLoading = true;
      });

      final user = Supabase.instance.client.auth.currentUser;
      final session = Supabase.instance.client.auth.currentSession;

      if (user == null || session == null) {
        if (mounted) {
          Navigator.of(
            context,
          ).pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
        }
        return;
      }

      final baseUrl = _authService.getBaseUrl();
      final headers = {
        'Authorization': 'Bearer ${session.accessToken}',
        'Content-Type': 'application/json',
      };

      // 1. Fetch Profile Data
      final profileRes = await http.get(
        Uri.parse('$baseUrl/profile'),
        headers: headers,
      );
      if (profileRes.statusCode == 200) {
        _profileData = jsonDecode(profileRes.body);
      } else {
        // Fallback to Supabase
        _profileData = await Supabase.instance.client
            .from('profiles')
            .select()
            .eq('id', user.id)
            .maybeSingle();
      }

      // 2. Fetch Stats
      final statsRes = await http.get(
        Uri.parse('$baseUrl/delivery/stats'),
        headers: headers,
      );
      if (statsRes.statusCode == 200) {
        final stats = jsonDecode(statsRes.body);
        _totalEarnings = (stats['totalEarnings'] as num?)?.toInt() ?? 0;
        _totalShipments = (stats['totalShipments'] as num?)?.toInt() ?? 0;
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading profile: $e');
      if (mounted) {
        setState(() {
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
  static const Color outlineVariant = Color(0xFFc7c6ce);
  static const Color navIconInactive = Color(0xFFACBAC4);

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: primaryContainer)),
      );
    }

    return Scaffold(
      backgroundColor: surface,
      appBar: _buildAppBar(),
      body: RefreshIndicator(
        onRefresh: _fetchProfileData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeroAndStats(),
              const SizedBox(height: 56),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionHeader('Driver Information'),
                    _buildInfoSection(),
                    const SizedBox(height: 32),

                    _buildSectionHeader('Account Settings'),
                    _buildSettingsSection(),
                    const SizedBox(height: 32),

                    _buildLogoutSection(),
                    const SizedBox(height: 48),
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
      centerTitle: true,
      title: const Text(
        'Delivery Profile',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.settings_outlined, color: Colors.white),
          onPressed: () {},
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildHeroAndStats() {
    final String name = _profileData?['full_name'] ?? 'Driver Name';
    final String wilaya = _profileData?['wilaya'] ?? 'Unknown Location';
    final String? imageUrl = _profileData?['avatarUrl'];
    final double rating = (_profileData?['rating'] as num?)?.toDouble() ?? 5.0;

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Container(
          height: 220,
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF30364F), Color(0xFF1565C0)],
            ),
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(32),
              bottomRight: Radius.circular(32),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 46,
                backgroundColor: Colors.white.withOpacity(0.2),
                backgroundImage: imageUrl != null
                    ? NetworkImage(imageUrl)
                    : null,
                child: imageUrl == null
                    ? Text(
                        name[0].toUpperCase(),
                        style: const TextStyle(
                          fontSize: 32,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      )
                    : null,
              ),
              const SizedBox(height: 12),
              Text(
                name,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.location_on,
                    size: 14,
                    color: Colors.white70,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    wilaya,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
        Positioned(
          bottom: -40,
          left: 20,
          right: 20,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem('Total Jobs', '$_totalShipments'),
                _buildStatDivider(),
                _buildStatItem('Earnings', '${_totalEarnings}DA'),
                _buildStatDivider(),
                _buildStatItem('Rating', rating.toStringAsFixed(1)),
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
            fontWeight: FontWeight.w800,
            color: primary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: secondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildStatDivider() =>
      Container(height: 30, width: 1, color: outlineVariant.withOpacity(0.4));

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 12),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: secondary,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildInfoSection() {
    final String email =
        Supabase.instance.client.auth.currentUser?.email ?? 'No email';
    final String phone = _profileData?['phone_number'] ?? 'Not provided';
    final String address = _profileData?['full_address'] ?? 'Not provided';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: outlineVariant.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          _buildInfoTile(Icons.email_outlined, 'Email', email),
          const Divider(height: 1, indent: 56),
          _buildInfoTile(Icons.phone_outlined, 'Phone Number', phone),
          const Divider(height: 1, indent: 56),
          _buildInfoTile(
            Icons.local_shipping_outlined,
            'Vehicle Info',
            'Standard Delivery',
          ),
          const Divider(height: 1, indent: 56),
          _buildInfoTile(Icons.home_outlined, 'Base Region', address),
        ],
      ),
    );
  }

  Widget _buildInfoTile(IconData icon, String title, String value) {
    return ListTile(
      leading: Icon(icon, color: primary, size: 22),
      title: Text(
        title,
        style: const TextStyle(fontSize: 12, color: secondary),
      ),
      subtitle: Text(
        value,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: primary,
        ),
      ),
    );
  }

  Widget _buildSettingsSection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: outlineVariant.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          _buildSettingsTile(
            Icons.history,
            'Delivery History',
            onTap: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const DeliveryHistoryScreen()),
            ),
          ),
          const Divider(height: 1, indent: 56),
          _buildSettingsTile(
            Icons.privacy_tip_outlined,
            'Privacy Policy',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PrivacyPolicyPage()),
            ),
          ),
          const Divider(height: 1, indent: 56),
          _buildSettingsTile(
            Icons.help_outline,
            'Support Center',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SupportCenterPage()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsTile(
    IconData icon,
    String title, {
    VoidCallback? onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: primary, size: 22),
      title: Text(
        title,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      trailing: const Icon(Icons.chevron_right, size: 20),
      onTap: onTap,
    );
  }

  Widget _buildLogoutSection() {
    return ElevatedButton.icon(
      onPressed: () => _authService.signOut(context),
      icon: const Icon(Icons.logout, size: 18),
      label: const Text('LOGOUT'),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFFFDECEC),
        foregroundColor: const Color(0xFFD32F2F),
        elevation: 0,
        minimumSize: const Size(double.infinity, 56),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFFFCDD2)),
        ),
      ),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: primaryContainer,
        border: Border(
          top: BorderSide(color: navIconInactive.withOpacity(0.2)),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(
            Icons.local_shipping,
            'Board',
            onTap: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const DeliveryBoardScreen()),
            ),
          ),
          _buildNavItem(
            Icons.assignment_turned_in,
            'My Jobs',
            onTap: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const MyJobsScreen()),
            ),
          ),
          _buildNavItem(
            Icons.history,
            'History',
            onTap: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const DeliveryHistoryScreen()),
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
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}
