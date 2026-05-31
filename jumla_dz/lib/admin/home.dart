import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'admin_shell.dart';
import 'orderOversightScreen.dart';

// ── Navigator used by AdminShell to switch to other admin pages ─────────────
class _OverviewNavigator extends AdminPageNavigator {
  @override
  void go(BuildContext context, AdminPage page) {
    if (page == AdminPage.overview) return;
    AdminPageNavigator.replace(context, const OrderOversightScreen());
  }
}

class AdminOverviewPage extends StatefulWidget {
  const AdminOverviewPage({super.key});

  @override
  State<AdminOverviewPage> createState() => _AdminOverviewPageState();
}

class _AdminOverviewPageState extends State<AdminOverviewPage> {
  bool _isLoading = true;
  double _monthlyRevenue = 0;
  int _totalActiveUsers = 0;
  int _completedDeliveries = 0;
  List<dynamic> _recentActivity = [];

  @override
  void initState() {
    super.initState();
    _fetchAdminData();
  }

  String? _error;

  Future<void> _fetchAdminData() async {
    try {
      final session = Supabase.instance.client.auth.currentSession;
      final token = session?.accessToken;

      final url = 'https://api-jumla-fl7in.onrender.com/admin';
      final response = await http.get(
        Uri.parse(url),
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _monthlyRevenue = (data['monthlyRevenue'] ?? 0).toDouble();
          _totalActiveUsers = data['totalActiveUsers'] ?? 0;
          _completedDeliveries = data['completedDeliveries'] ?? 0;
          _recentActivity = data['recentActivity'] ?? [];
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = 'Status: ${response.statusCode}\nBody: ${response.body}';
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching admin data: $e');
      setState(() {
        _error = 'Error: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator(
            color: Color(0xFF30364F))),
      );
    }

    return AdminShell(
      currentPage: AdminPage.overview,
      pageNavigator: _OverviewNavigator(),
      onRefresh: _fetchAdminData,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_error != null)
              Container(
                margin: const EdgeInsets.only(bottom: 24),
                padding: const EdgeInsets.all(16),
                color: Colors.red.shade50,
                child: Text(
                  _error!,
                  style: TextStyle(color: Colors.red.shade900),
                ),
              ),
            const Text(
              "Overview",
              style: TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.w900,
                color: Color(0xFF30364F),
                letterSpacing: -1,
              ),
            ),
            const Text(
              "Command central for Jumla wholesale operations.",
              style: TextStyle(fontSize: 18, color: Color(0xFFACBAC4)),
            ),
            const SizedBox(height: 32),
            _buildStatsGrid(),
            const SizedBox(height: 32),
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth > 800) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 2, child: _buildGrowthChart()),
                      const SizedBox(width: 24),
                      Expanded(child: _buildRecentActivity()),
                    ],
                  );
                } else {
                  return Column(
                    children: [
                      _buildGrowthChart(),
                      const SizedBox(height: 24),
                      _buildRecentActivity(),
                    ],
                  );
                }
              },
            ),
            const SizedBox(height: 32),
            _buildHeroSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsGrid() {
    return LayoutBuilder(
      builder: (context, constraints) {
        int count = constraints.maxWidth > 800 ? 3 : 1;
        return GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: count,
          crossAxisSpacing: 24,
          mainAxisSpacing: 24,
          childAspectRatio: 2,
          children: [
            _statCard(
              "Total Revenue", 
              "${NumberFormat('#,##0.00', 'en_US').format(_monthlyRevenue)} DA", 
              "Monthly (Est.)"
            ),
            _statCard(
              "Total Active Users",
              NumberFormat('#,##0', 'en_US').format(_totalActiveUsers),
              "Active now",
              isUserCard: true,
            ),
            _statCard(
              "Completed Deliveries",
              NumberFormat('#,##0', 'en_US').format(_completedDeliveries),
              "On Track",
              icon: Icons.check_circle,
            ),
          ],
        );
      },
    );
  }

  Widget _statCard(
    String label,
    String value,
    String sub, {
    bool isUserCard = false,
    IconData? icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label.toUpperCase(),
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFACBAC4),
                  letterSpacing: 1,
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF30364F),
                ),
              ),
            ],
          ),
          Row(
            children: [
              if (icon != null)
                Icon(icon, size: 16, color: const Color(0xFF30364F)),
              if (icon != null) const SizedBox(width: 4),
              Text(
                sub,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF30364F),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGrowthChart() {
    return Container(
      height: 400,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Platform Growth",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const Text(
            "Wholesaler vs. Retailer acquisition velocity",
            style: TextStyle(color: Color(0xFFACBAC4), fontSize: 13),
          ),
          const Spacer(),
          SizedBox(
            height: 200,
            width: double.infinity,
            child: CustomPaint(painter: ChartPainter()),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentActivity() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "RECENT ACTIVITY",
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          if (_recentActivity.isEmpty)
            const Text("No recent activity.", style: TextStyle(color: Colors.grey)),
          ..._recentActivity.take(5).map((activity) {
            String role = activity['role']?.toString().toUpperCase() ?? 'USER';
            String name = activity['business_name'] ?? activity['id']?.toString().substring(0, 8) ?? 'Unknown';
            String date = activity['created_at'] != null ? activity['created_at'].toString().split('T').first : '';
            return _activityItem(
              "New $role Registered",
              "$name joined $date",
              const Color(0xFF30364F),
            );
          }),
        ],
      ),
    );
  }

  Widget _activityItem(String title, String subtitle, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 4),
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFACBAC4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroSection() {
    return Container(
      height: 250,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFF30364F), Colors.black87],
        ),
      ),
      padding: const EdgeInsets.all(32),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            "NETWORK INSIGHTS",
            style: TextStyle(
              color: Color(0xFFACBAC4),
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
          SizedBox(height: 8),
          Text(
            "Optimizing supply chains across\n14 sovereign territories.",
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w900,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }

}

class ChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF30364F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    final path = Path();
    path.moveTo(0, size.height * 0.8);
    path.quadraticBezierTo(
      size.width * 0.25,
      size.height * 0.7,
      size.width * 0.5,
      size.height * 0.4,
    );
    path.quadraticBezierTo(
      size.width * 0.75,
      size.height * 0.6,
      size.width,
      size.height * 0.2,
    );

    final fillPath = Path.from(path);
    fillPath.lineTo(size.width, size.height);
    fillPath.lineTo(0, size.height);
    fillPath.close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [const Color(0xFF30364F).withOpacity(0.2), Colors.transparent],
      ).createShader(Rect.fromLTRB(0, 0, size.width, size.height));

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
