import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/auth_service.dart';
import 'profileScreen.dart';
import 'package:b2b_app_/shared/widgets/rating_popup.dart';
import 'package:b2b_backend/repositories/profileRepository.dart';
import 'myJobsScreen.dart';
import 'home.dart';

class DeliveryHistoryScreen extends StatefulWidget {
  const DeliveryHistoryScreen({super.key});

  @override
  State<DeliveryHistoryScreen> createState() => _DeliveryHistoryScreenState();
}

class _DeliveryHistoryScreenState extends State<DeliveryHistoryScreen> {
  final AuthService _authService = AuthService();
  bool _isLoading = true;
  List<Map<String, dynamic>> _deliveries = [];
  int _totalEarnings = 0;

  @override
  void initState() {
    super.initState();
    _fetchHistory();
  }

  Future<void> _fetchHistory() async {
    setState(() => _isLoading = true);
    try {
      final session = Supabase.instance.client.auth.currentSession;
      if (session == null) return;

      final baseUrl = _authService.getBaseUrl();
      final res = await http.get(
        Uri.parse('$baseUrl/shipments/history'),
        headers: {
          'Authorization': 'Bearer ${session.accessToken}',
          'Content-Type': 'application/json',
        },
      );

      if (res.statusCode == 200) {
        final List<dynamic> data = jsonDecode(res.body);
        final deliveries = data.cast<Map<String, dynamic>>();
        final total = deliveries.fold<int>(
          0,
          (sum, d) => sum + ((d['earnings'] as num?)?.toInt() ?? 0),
        );
        setState(() {
          _deliveries = deliveries;
          _totalEarnings = total;
        });
      }
    } catch (e) {
      debugPrint('Error fetching history: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF30364F),
        elevation: 4,
        shadowColor: const Color(0x0A1A2138),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Delivery History',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _fetchHistory,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF30364F)))
          : RefreshIndicator(
              onRefresh: _fetchHistory,
              color: const Color(0xFF30364F),
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
                children: [
                  _EarningsCard(
                    totalEarnings: _totalEarnings,
                    totalDeliveries: _deliveries.length,
                  ),
                  const SizedBox(height: 32),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Recent Deliveries',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1A2138),
                          letterSpacing: -0.5,
                        ),
                      ),
                      Text(
                        '${_deliveries.length} total',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF536069).withOpacity(0.8),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_deliveries.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 48.0),
                        child: Column(
                          children: [
                            Icon(Icons.history_toggle_off,
                                size: 64, color: Color(0xFFACBAC4)),
                            SizedBox(height: 16),
                            Text(
                              'No completed deliveries yet',
                              style: TextStyle(
                                fontSize: 16,
                                color: Color(0xFF536069),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ..._deliveries.map((d) => _DeliveryCard(
                          delivery: d,
                          onRatingSuccess: _fetchHistory,
                        )),
                ],
              ),
            ),
      bottomNavigationBar: _buildBottomNav(context),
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
          _buildNavItem(context, Icons.assignment_turned_in, 'My Jobs'),
          _buildNavItem(context, Icons.history, 'History', isActive: true),
          _buildNavItem(context, Icons.person, 'Profile'),
        ],
      ),
    );
  }

  Widget _buildNavItem(BuildContext context, IconData icon, String label, {bool isActive = false}) {
    final color = isActive ? Colors.white : const Color(0xFFACBAC4);
    final opacity = isActive ? 1.0 : 0.7;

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

// ─────────────────────────────────────────────
// Earnings Summary Card
// ─────────────────────────────────────────────
class _EarningsCard extends StatelessWidget {
  final int totalEarnings;
  final int totalDeliveries;

  const _EarningsCard({
    required this.totalEarnings,
    required this.totalDeliveries,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF30364F), Color(0xFF1A2138)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F1A2138),
            blurRadius: 20,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -40,
            right: -40,
            child: Container(
              width: 128,
              height: 128,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            bottom: -20,
            left: -20,
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TOTAL EARNINGS',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.5,
                        color: const Color(0xFF999FBD),
                      ),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '$totalEarnings DA',
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                height: 60,
                width: 1,
                color: Colors.white.withOpacity(0.1),
                margin: const EdgeInsets.symmetric(horizontal: 16),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TOTAL DELIVERIES',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.5,
                        color: const Color(0xFF999FBD),
                      ),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '$totalDeliveries',
                            style: const TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Completed',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF999FBD),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Individual Delivery Card
// ─────────────────────────────────────────────
class _DeliveryCard extends StatelessWidget {
  final Map<String, dynamic> delivery;
  final VoidCallback onRatingSuccess;

  const _DeliveryCard({
    required this.delivery,
    required this.onRatingSuccess,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFC7C6CE).withOpacity(0.2)),
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x05000000),
            blurRadius: 20,
            offset: Offset(0, 4),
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '#${delivery['trackingNumber'] ?? 'N/A'}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: Color(0xFF1A2138),
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _formatDate(delivery['deliveredAt']),
                      style: const TextStyle(fontSize: 12, color: Color(0xFF536069)),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F0DB),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFF1A2138).withOpacity(0.05),
                  ),
                ),
                child: const Text(
                  'DELIVERED',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: Color(0xFF1A2138),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  const SizedBox(height: 4),
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFF1A2138), width: 2),
                    ),
                  ),
                  Container(
                    width: 2,
                    height: 32,
                    color: const Color(0xFFC7C6CE).withOpacity(0.3),
                    margin: const EdgeInsets.symmetric(vertical: 4),
                  ),
                  Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFF2E7D32),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'PICKUP',
                      style: TextStyle(fontSize: 11, color: Color(0xFF536069)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      delivery['pickupCity'] ?? 'Unknown',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A2138),
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'DROP-OFF',
                      style: TextStyle(fontSize: 11, color: Color(0xFF536069)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      delivery['dropoffCity'] ?? 'Unknown',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A2138),
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF9F9F9),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8E8E8),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.inventory_2_outlined,
                          color: Color(0xFF536069),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              delivery['wholesalerName'] ?? '—',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF536069),
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                            Text(
                              delivery['cargo'] ?? '—',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1A2138),
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '+${delivery['earnings'] ?? 0} DA',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF2E7D32),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: Color(0xFFE2E2E2)),
          const SizedBox(height: 16),
          const Text(
            'RATE EXPERIENCE',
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
              // Button: Rate Retailer
              if (delivery['retailerId'] != null && !(delivery['deliverymanRatedRetailer'] ?? false))
                Expanded(
                  child: _RatingButton(
                    label: 'Retailer',
                    onPressed: () => _openRatingDialog(
                      context,
                      targetId: delivery['retailerId'],
                      targetName: 'Retailer',
                      flag: 'deliveryman_rated_retailer',
                    ),
                  ),
                ),
              
              if (delivery['retailerId'] != null && !(delivery['deliverymanRatedRetailer'] ?? false) && 
                  delivery['wholesalerId'] != null && !(delivery['deliverymanRatedWholesaler'] ?? false))
                const SizedBox(width: 12),

              // Button: Rate Wholesaler
              if (delivery['wholesalerId'] != null && !(delivery['deliverymanRatedWholesaler'] ?? false))
                Expanded(
                  child: _RatingButton(
                    label: 'Wholesaler',
                    icon: Icons.store_outlined,
                    onPressed: () => _openRatingDialog(
                      context,
                      targetId: delivery['wholesalerId'],
                      targetName: delivery['wholesalerName'] ?? 'Wholesaler',
                      flag: 'deliveryman_rated_wholesaler',
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDate(dynamic rawDate) {
    if (rawDate == null) return 'Unknown date';
    try {
      final dt = DateTime.parse(rawDate.toString()).toLocal();
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ];
      return '${months[dt.month - 1]} ${dt.day}, ${dt.year} • ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return rawDate.toString();
    }
  }

  void _openRatingDialog(
    BuildContext context, {
    required String targetId,
    required String targetName,
    required String flag,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => RatingPopupWidget(
        orderId: delivery['orderId'],
        targetProfileId: targetId,
        targetName: targetName,
        ratingFlagColumn: flag,
        profileRepository: ProfileRepository(Supabase.instance.client),
      ),
    ).then((result) {
      if (result == true) {
        onRatingSuccess();
      }
    });
  }
}

class _RatingButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final IconData icon;

  const _RatingButton({
    required this.label,
    required this.onPressed,
    this.icon = Icons.person_outline,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF30364F),
        elevation: 0,
        side: BorderSide(color: const Color(0xFF30364F).withOpacity(0.2)),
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
}
