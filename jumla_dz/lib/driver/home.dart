import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/auth_service.dart';
import 'myJobsScreen.dart';
import 'deliveryHistoryScreen.dart';
import 'profileScreen.dart';

class DeliveryBoardScreen extends StatefulWidget {
  const DeliveryBoardScreen({super.key});

  @override
  State<DeliveryBoardScreen> createState() => _DeliveryBoardScreenState();
}

// --- COLOR PALETTE ---
const Color primary = Color(0xFF1a2138);
const Color primaryContainer = Color(0xFF30364f);
const Color secondary = Color(0xFF536069);
const Color surfaceContainer = Color(0xFFeeeeee);
const Color surfaceContainerLow = Color(0xFFf3f3f4);
const Color errorColor = Color(0xFFba1a1a);
const Color errorContainer = Color(0xFFffdad6);
const Color successDeep = Color(0xFF2E7D32);
const Color accentLemon = Color(0xFFF0F0DB);
const Color outlineVariant = Color(0xFFc7c6ce);
const Color navIconInactive = Color(0xFFACBAC4);

class _DeliveryBoardScreenState extends State<DeliveryBoardScreen> {
  final AuthService _authService = AuthService();
  bool _isLoading = true;
  String _driverName = 'Driver';
  String? _userImageUrl;
  String _driverRegion = 'Region'; 
  int _todayEarnings = 0;
  List<Map<String, dynamic>> _availableJobs = [];

  @override
  void initState() {
    super.initState();
    _fetchJobData();
  }

  Future<void> _fetchJobData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    
    try {
      final session = Supabase.instance.client.auth.currentSession;
      if (session == null) {
        debugPrint('No current session found');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Session expired. Please log in again.')),
          );
        }
        return;
      }
      
      final headers = {
        'Authorization': 'Bearer ${session.accessToken}',
        'Content-Type': 'application/json',
      };
      
      final baseUrl = _authService.getBaseUrl();
      
      // Fetch Profile
      try {
        final profile = await Supabase.instance.client
            .from('profiles')
            .select('full_name, avatarUrl')
            .eq('id', session.user.id)
            .maybeSingle();
        if (profile != null && mounted) {
          setState(() {
             _driverName = profile['full_name'] ?? 'Driver';
             _userImageUrl = profile['avatarUrl'];
          });
        }
        
        final deliveryProfile = await Supabase.instance.client
            .from('delivery_profiles')
            .select('wilaya')
            .eq('id', session.user.id)
            .maybeSingle();
        if (deliveryProfile != null && mounted) {
          setState(() {
             _driverRegion = deliveryProfile['wilaya'] ?? 'Unknown Region';
          });
        }
      } catch (e) {
        debugPrint('Error fetching profile: $e');
      }

      // Fetch Stats (Earnings)
      try {
        final statsRes = await http.get(
          Uri.parse('$baseUrl/delivery/stats'),
          headers: headers,
        );
        if (statsRes.statusCode == 200) {
          final stats = jsonDecode(statsRes.body);
          if (mounted) {
            setState(() {
              _todayEarnings = (stats['todayEarnings'] as num?)?.toInt() ?? 0;
            });
          }
        }
      } catch (e) {
        debugPrint('Error fetching stats: $e');
      }

      // Fetch Jobs
      final jobsRes = await http.get(
        Uri.parse('$baseUrl/shipments/available'),
        headers: headers,
      );
      
      if (jobsRes.statusCode == 200) {
        final List<dynamic> data = jsonDecode(jobsRes.body);
        if (mounted) {
          setState(() {
            _availableJobs = data.map((e) => e as Map<String, dynamic>).toList();
          });
        }
      } else {
        debugPrint('Fetch Jobs failed: ${jobsRes.statusCode} ${jobsRes.body}');
        if (mounted) {
           ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Server Error: ${jobsRes.statusCode}')),
          );
        }
      }
    } catch (e) {
      debugPrint('Error fetching job data: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Network Error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _acceptJob(String jobId) async {
    try {
      final session = Supabase.instance.client.auth.currentSession;
      if (session == null) return;
      final accessToken = session.accessToken;
      final headers = {
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
      };
      final baseUrl = _authService.getBaseUrl();

      final res = await http.post(
        Uri.parse('$baseUrl/shipments/$jobId/accept'),
        headers: headers,
      );
      if (res.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Job accepted successfully!'),
                backgroundColor: successDeep),
          );
        }
        _fetchJobData(); // refresh list
      } else {
        String serverError = res.body;
        try {
          final decoded = jsonDecode(res.body) as Map<String, dynamic>;
          serverError = decoded['error']?.toString() ?? res.body;
        } catch (_) {}
        throw Exception('[$res.statusCode] $serverError');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Error: $e'),
              backgroundColor: errorColor,
              duration: const Duration(seconds: 6)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: primary))
          : RefreshIndicator(
              onRefresh: _fetchJobData,
              color: primary,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildDriverProfile(),
                    const SizedBox(height: 24),
                    _buildFilters(),
                    const SizedBox(height: 24),
                    _buildJobCards(),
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
      centerTitle: false,
      title: const Row(
        children: [
          Icon(Icons.local_shipping, color: Colors.white),
          SizedBox(width: 12),
          Text(
            'JUMLA',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.5,
              color: Colors.white,
            ),
          ),
        ],
      ),
      actions: [
        Container(
          margin: const EdgeInsets.only(right: 16),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Colors.greenAccent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Online',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDriverProfile() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: primaryContainer.withOpacity(0.04),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: _userImageUrl != null
                        ? Image.network(
                            _userImageUrl!,
                            width: 64,
                            height: 64,
                            fit: BoxFit.cover,
                          )
                        : Image.network(
                            'https://i.pravatar.cc/150?img=11',
                            width: 64,
                            height: 64,
                            fit: BoxFit.cover,
                          ),
                  ),
                  Positioned(
                    bottom: -4,
                    right: -4,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.verified,
                        color: successDeep,
                        size: 16,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _driverName,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: primary,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.location_on, size: 14, color: secondary),
                        const SizedBox(width: 4),
                        Text(
                          '$_driverRegion • ${_availableJobs.length} jobs available',
                          style: const TextStyle(fontSize: 14, color: secondary),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    "TODAY'S EARNINGS",
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                      color: secondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: accentLemon,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.payments_outlined, color: primary, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          '$_todayEarnings DA',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          _buildFilterChip('All Jobs (${_availableJobs.length})', isSelected: true),
          _buildFilterChip('Urgent (0)'),
          _buildFilterChip('Nearby (<200km)'),
          _buildFilterChip('High Pay'),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, {bool isSelected = false}) {
    return Container(
      margin: const EdgeInsets.only(right: 12),
      child: Material(
        color: isSelected ? primary : surfaceContainer,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () {},
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
            child: Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : secondary,
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildJobCards() {
    if (_availableJobs.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 64.0),
          child: Column(
            children: [
              Icon(Icons.inventory_2_outlined, size: 48, color: secondary.withOpacity(0.5)),
              const SizedBox(height: 16),
              const Text(
                'No jobs available',
                style: TextStyle(color: secondary, fontSize: 16),
              ),
            ],
          ),
        ),
      );
    }
    
    return Column(
      children: _availableJobs.map((job) {
        return _buildJobCard(
          id: job['id'].toString().length > 8 ? job['id'].toString().substring(0, 8).toUpperCase() : job['id'].toString().toUpperCase(),
          priorityType: job['priorityType'] ?? 'Normal',
          priorityColor: errorColor, 
          priorityBg: errorContainer, 
          pickupCity: job['pickupCity'] ?? 'Unknown',
          pickupLoc: job['pickupLoc'] ?? 'Unknown',
          dropoffCity: job['dropoffCity'] ?? 'Unknown',
          dropoffLoc: job['dropoffLoc'] ?? 'Unknown',
          distance: job['distance'] ?? 'N/A',
          cargo: job['cargo'] ?? 'Unknown',
          price: job['price'] ?? '0 DA',
          onAccept: () => _acceptJob(job['id']),
        );
      }).toList(),
    );
  }

  Widget _buildJobCard({
    required String id,
    required String priorityType,
    required Color priorityColor,
    required Color priorityBg,
    Color? borderColor,
    required String pickupCity,
    required String pickupLoc,
    required String dropoffCity,
    required String dropoffLoc,
    required String distance,
    required String cargo,
    required String price,
    required VoidCallback onAccept,
  }) {
    final effectiveBorderColor = borderColor ?? priorityColor;

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: effectiveBorderColor, width: 4)),
        boxShadow: [
          BoxShadow(
            color: primary.withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth > 600;

            if (isDesktop) {
                return Row(
                  children: [
                    Expanded(flex: 2, child: _buildJobDetails(id, priorityType, priorityBg, priorityColor, pickupCity, pickupLoc, distance, dropoffCity, dropoffLoc)),
                    Container(
                      width: 1,
                      height: 80,
                      color: outlineVariant.withOpacity(0.2),
                      margin: const EdgeInsets.symmetric(horizontal: 24),
                    ),
                    Expanded(flex: 1, child: _buildJobAction(isDesktop, cargo, onAccept, price)),
                  ],
                );
            } else {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildJobDetails(id, priorityType, priorityBg, priorityColor, pickupCity, pickupLoc, distance, dropoffCity, dropoffLoc),
                    const SizedBox(height: 24),
                    const Divider(color: surfaceContainer),
                    const SizedBox(height: 16),
                    _buildJobAction(isDesktop, cargo, onAccept, price),
                  ],
                );
            }
          },
        ),
      ),
    );
  }

  Widget _buildJobDetails(String id, String priorityType, Color priorityBg, Color priorityColor, String pickupCity, String pickupLoc, String distance, String dropoffCity, String dropoffLoc) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'ID: $id',
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.5, color: secondary),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: priorityBg, borderRadius: BorderRadius.circular(4)),
              child: Text(
                priorityType.toUpperCase(),
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1, color: priorityColor),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: _buildRoutePoint('PICKUP', pickupCity, pickupLoc)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Column(
                children: [
                  const Icon(Icons.trending_flat, color: navIconInactive),
                  Text(distance, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: secondary)),
                ],
              ),
            ),
            Expanded(child: _buildRoutePoint('DROP-OFF', dropoffCity, dropoffLoc)),
          ],
        ),
      ],
    );
  }

  Widget _buildJobAction(bool isDesktop, String cargo, VoidCallback onAccept, String price) {
    return Column(
      crossAxisAlignment: isDesktop ? CrossAxisAlignment.end : CrossAxisAlignment.stretch,
      children: [
        Column(
          crossAxisAlignment: isDesktop ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            const Text(
              'CARGO',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1, color: secondary),
            ),
            const SizedBox(height: 4),
            Text(cargo, style: const TextStyle(fontWeight: FontWeight.w600, color: primary)),
          ],
        ),
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: onAccept,
          style: ElevatedButton.styleFrom(
            backgroundColor: successDeep,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            elevation: 8,
            shadowColor: successDeep.withOpacity(0.4),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(price, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
              Container(width: 1, height: 16, color: Colors.white.withOpacity(0.3), margin: const EdgeInsets.symmetric(horizontal: 12)),
              const Text(
                'ACCEPT JOB',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1, color: Colors.white),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRoutePoint(String label, String city, String loc) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            letterSpacing: 1,
            color: secondary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          city,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: primary,
          ),
        ),
        Text(loc, style: const TextStyle(fontSize: 14, color: secondary)),
      ],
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
          _buildNavItem(context, Icons.local_shipping, 'Board', isActive: true),
          _buildNavItem(context, Icons.assignment_turned_in, 'My Jobs'),
          _buildNavItem(context, Icons.history, 'History'),
          _buildNavItem(context, Icons.person, 'Profile'),
        ],
      ),
    );
  }

  Widget _buildNavItem(BuildContext context, IconData icon, String label, {bool isActive = false}) {
    final color = isActive ? Colors.white : navIconInactive;
    return InkWell(
      onTap: () {
        if (isActive) return;
        if (label == 'Board') {
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const DeliveryBoardScreen()));
        } else if (label == 'My Jobs') {
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MyJobsScreen()));
        } else if (label == 'History') {
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const DeliveryHistoryScreen()));
        } else if (label == 'Profile') {
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const DriverProfileScreen()));
        }
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 4),
          Text(
            label.toUpperCase(),
            style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w600, letterSpacing: 1),
          ),
        ],
      ),
    );
  }
}
