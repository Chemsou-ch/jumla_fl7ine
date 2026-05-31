import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/auth_service.dart';
import 'deliveryHistoryScreen.dart';
import 'home.dart';
import 'profileScreen.dart';

class MyJobsScreen extends StatefulWidget {
  const MyJobsScreen({super.key});

  @override
  State<MyJobsScreen> createState() => _MyJobsScreenState();
}

class _MyJobsScreenState extends State<MyJobsScreen> {
  final AuthService _authService = AuthService();
  bool _isLoading = true;
  List<Map<String, dynamic>> _activeJobs = [];

  @override
  void initState() {
    super.initState();
    _fetchActiveJobs();
  }

  Future<void> _fetchActiveJobs() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final session = Supabase.instance.client.auth.currentSession;
      if (session == null) return;

      final baseUrl = _authService.getBaseUrl();
      final res = await http.get(
        Uri.parse('$baseUrl/shipments/active'),
        headers: {
          'Authorization': 'Bearer ${session.accessToken}',
          'Content-Type': 'application/json',
        },
      );

      if (res.statusCode == 200) {
        final List<dynamic> data = jsonDecode(res.body);
        setState(() {
          _activeJobs = data.cast<Map<String, dynamic>>();
        });
      }
    } catch (e) {
      debugPrint('Error fetching jobs: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _updateStatus(
    String jobId,
    String endpoint,
    String successMsg,
  ) async {
    try {
      final session = Supabase.instance.client.auth.currentSession;
      if (session == null) return;

      final baseUrl = _authService.getBaseUrl();
      final url = '$baseUrl/shipments/$jobId/$endpoint';

      final res = await http.post(
        Uri.parse(url),
        headers: {
          'Authorization': 'Bearer ${session.accessToken}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({}), // POD can be added later for 'delivered'
      );

      if (res.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(successMsg), backgroundColor: Colors.green),
          );
        }
        _fetchActiveJobs();
      } else {
        String errorMsg = res.body;
        try {
          final decoded = jsonDecode(res.body);
          errorMsg = decoded['error'] ?? res.body;
        } catch (_) {}
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: $errorMsg'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF30364F),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'My Active Jobs',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _fetchActiveJobs,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF30364F)),
            )
          : RefreshIndicator(
              onRefresh: _fetchActiveJobs,
              color: const Color(0xFF30364F),
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 24.0,
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16.0),
                    child: Text(
                      'Active Assignments (${_activeJobs.length})',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A1A2E),
                      ),
                    ),
                  ),
                  if (_activeJobs.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 64.0),
                        child: Column(
                          children: [
                            Icon(
                              Icons.inventory_2_outlined,
                              size: 64,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'No active jobs at the moment',
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ..._activeJobs.map((job) => _buildJobCard(job)),
                ],
              ),
            ),
      bottomNavigationBar: _buildBottomNav(context),
    );
  }

  Widget _buildJobCard(Map<String, dynamic> job) {
    final status = job['status'] as String;
    String statusLabel = 'UNKNOWN';
    Color statusBg = Colors.grey.shade100;
    Color statusText = Colors.grey.shade600;
    String actionLabel = 'UPDATE';
    String endpoint = '';
    String successMsg = '';

    if (status == 'assigned') {
      statusLabel = 'WAITING FOR PICKUP';
      statusBg = Colors.orange.shade50;
      statusText = Colors.orange.shade600;
      actionLabel = 'Arrived at Pickup';
      endpoint = 'picked_up';
      successMsg = 'Picked up successfully!';
    } else if (status == 'picked_up') {
      statusLabel = 'PICKED UP';
      statusBg = Colors.blue.shade50;
      statusText = Colors.blue.shade600;
      actionLabel = 'Start Delivery';
      endpoint = 'in_transit';
      successMsg = 'Shipment is now in transit!';
    } else if (status == 'in_transit') {
      statusLabel = 'IN TRANSIT';
      statusBg = Colors.purple.shade50;
      statusText = Colors.purple.shade600;
      actionLabel = 'Confirm Delivery';
      endpoint = 'delivered';
      successMsg = 'Delivery completed!';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFC7C6CE).withOpacity(0.1)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: statusText,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '#${job['tracking_number'] ?? (job['id'].toString().length > 8 ? job['id'].toString().substring(0, 8) : job['id'].toString())}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF30364F),
                    ),
                  ),
                ],
              ),
              const Icon(
                Icons.local_shipping_outlined,
                color: Color(0xFF30364F),
                size: 20,
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildLocationRow(
            Icons.radio_button_checked,
            job['pickupCity'],
            job['pickupLoc'],
            isStart: true,
          ),
          Padding(
            padding: const EdgeInsets.only(left: 4.0),
            child: Container(width: 2, height: 20, color: Colors.grey.shade200),
          ),
          _buildLocationRow(
            Icons.place,
            job['dropoffCity'],
            job['dropoffLoc'],
            isEnd: true,
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF9F9F9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.inventory_2_outlined,
                  color: Color(0xFFACBAC4),
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${job['wholesalerName']} - ${job['cargo']}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF536069),
                    ),
                  ),
                ),
                Text(
                  job['price'] ?? '—',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF30364F),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => _updateStatus(job['id'], endpoint, successMsg),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF30364F),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                actionLabel,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationRow(
    IconData icon,
    String? city,
    String? address, {
    bool isStart = false,
    bool isEnd = false,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          size: 10,
          color: isStart ? const Color(0xFF30364F) : Colors.green,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                city ?? 'Unknown',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A2E),
                ),
              ),
              Text(
                address ?? 'Unknown address',
                style: const TextStyle(fontSize: 11, color: Color(0xFFACBAC4)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBottomNav(BuildContext context) {
    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: const Color(0xFF30364F),
        border: Border(
          top: BorderSide(color: const Color(0xFFACBAC4).withOpacity(0.3)),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(context, Icons.local_shipping, 'Board'),
          _buildNavItem(
            context,
            Icons.assignment_turned_in,
            'My Jobs',
            isActive: true,
          ),
          _buildNavItem(context, Icons.history, 'History'),
          _buildNavItem(context, Icons.person, 'Profile'),
        ],
      ),
    );
  }

  Widget _buildNavItem(
    BuildContext context,
    IconData icon,
    String label, {
    bool isActive = false,
  }) {
    final color = isActive ? Colors.white : const Color(0xFFACBAC4);
    final opacity = isActive ? 1.0 : 0.7;

    return InkWell(
      onTap: () {
        if (isActive) return;
        if (label == 'Board') {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const DeliveryBoardScreen()),
          );
        } else if (label == 'My Jobs') {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const MyJobsScreen()),
          );
        } else if (label == 'History') {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const DeliveryHistoryScreen()),
          );
        } else if (label == 'Profile') {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const DriverProfileScreen()),
          );
        }
      },
      child: Opacity(
        opacity: opacity,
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
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
