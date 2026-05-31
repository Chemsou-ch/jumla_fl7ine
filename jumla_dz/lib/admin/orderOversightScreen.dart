import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'admin_shell.dart';
import 'home.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Constants
// ─────────────────────────────────────────────────────────────────────────────
const _baseUrl = 'https://api-jumla-fl7in.onrender.com';
const _primaryColor = Color(0xFF30364F);
const _secondaryColor = Color(0xFFACBAC4);
const _surfaceColor = Color(0xFFF3F3F4);

// ── Navigator ─────────────────────────────────────────────────────────────────
class _OrdersNavigator extends AdminPageNavigator {
  @override
  void go(BuildContext context, AdminPage page) {
    if (page == AdminPage.orders) return;
    AdminPageNavigator.replace(context, const AdminOverviewPage());
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Screen widget
// ─────────────────────────────────────────────────────────────────────────────
class OrderOversightScreen extends StatefulWidget {
  const OrderOversightScreen({super.key});

  @override
  State<OrderOversightScreen> createState() => _OrderOversightScreenState();
}

class _OrderOversightScreenState extends State<OrderOversightScreen> {
  // ── state ──────────────────────────────────────────────────────────────────
  bool _loadingOrders = true;
  bool _loadingStats = true;
  String? _error;
  String? _statsError;

  List<Map<String, dynamic>> _allOrders = [];
  List<Map<String, dynamic>> _filteredOrders = [];

  int _activeOrders = 0;
  int _pendingApproval = 0;
  int _inTransit = 0;
  int _deliveredToday = 0;

  String _selectedStatus = 'All Statuses';
  DateTime? _selectedDate;
  final _dateController = TextEditingController();

  // ── lifecycle ──────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _fetchStats();
    _fetchOrders();
  }

  @override
  void dispose() {
    _dateController.dispose();
    super.dispose();
  }

  // ── helpers ────────────────────────────────────────────────────────────────
  String? get _token =>
      Supabase.instance.client.auth.currentSession?.accessToken;

  Map<String, String> get _headers => {
    if (_token != null) 'Authorization': 'Bearer $_token',
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  // ── data fetching ──────────────────────────────────────────────────────────

  Future<void> _fetchStats() async {
    try {
      final res = await http.get(
        Uri.parse('$_baseUrl/admin'),
        headers: _headers,
      );
      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        if (!mounted) return;
        setState(() {
          _activeOrders = data['activeOrders'] ?? 0;
          _pendingApproval = data['pendingApproval'] ?? 0;
          _inTransit = data['inTransit'] ?? 0;
          _deliveredToday = data['deliveredToday'] ?? 0;
          _loadingStats = false;
          _statsError = null;
        });
      } else {
        if (!mounted) return;
        setState(() {
          _loadingStats = false;
          _statsError = 'Status: ${res.statusCode} | Body: ${res.body}';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingStats = false;
        _statsError = 'Error: $e';
      });
    }
  }

  Future<void> _fetchOrders({DateTime? date}) async {
    setState(() {
      _loadingOrders = true;
      _error = null;
    });

    try {
      final uri = Uri.parse('$_baseUrl/admin/orders').replace(
        queryParameters: date != null
            ? {'date': DateFormat('yyyy-MM-dd').format(date)}
            : null,
      );

      final res = await http.get(uri, headers: _headers);

      if (!mounted) return;

      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        final orders = List<Map<String, dynamic>>.from(data['orders'] ?? []);
        setState(() {
          _allOrders = orders;
          _applyStatusFilter();
          _loadingOrders = false;
        });
      } else {
        final body = json.decode(res.body);
        setState(() {
          _error = body['error'] ?? 'Failed to load orders.';
          _loadingOrders = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Network error: $e';
        _loadingOrders = false;
      });
    }
  }

  void _applyStatusFilter() {
    if (_selectedStatus == 'All Statuses') {
      _filteredOrders = List.from(_allOrders);
    } else {
      final key = _selectedStatus.toLowerCase().replaceAll(' ', '_');
      _filteredOrders = _allOrders
          .where(
            (o) =>
                (o['status'] as String?)?.toLowerCase() == key ||
                (o['status'] as String?)?.toLowerCase() ==
                    _selectedStatus.toLowerCase(),
          )
          .toList();
    }
  }

  Future<void> _pickDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2023),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: _primaryColor),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _dateController.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  void _applyFilters() {
    _fetchStats();
    _fetchOrders(date: _selectedDate).then((_) => setState(_applyStatusFilter));
  }

  void _clearDate() {
    setState(() {
      _selectedDate = null;
      _dateController.clear();
    });
    _fetchStats();
    _fetchOrders();
  }

  void _refresh() {
    _fetchStats();
    _fetchOrders(date: _selectedDate);
  }

  // ── build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return AdminShell(
      currentPage: AdminPage.orders,
      pageNavigator: _OrdersNavigator(),
      onRefresh: _refresh,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 32),
            _buildSummaryCards(),
            const SizedBox(height: 24),
            _buildFilters(),
            const SizedBox(height: 24),
            _buildOrdersTable(),
            const SizedBox(height: 16),
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  // ── Header ─────────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_statsError != null)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.warning, color: Colors.red),
                const SizedBox(width: 8),
                Expanded(child: Text(_statsError!, style: const TextStyle(color: Colors.red))),
              ],
            ),
          ),
        const Text(
          'Order Oversight',
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w900,
            color: _primaryColor,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Monitor and manage all active B2B transactions across the Jumla ecosystem.',
          style: TextStyle(color: _secondaryColor, fontSize: 16),
        ),
      ],
    );
  }

  // ── Summary Cards ──────────────────────────────────────────────────────────
  Widget _buildSummaryCards() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = constraints.maxWidth > 700
            ? 4
            : (constraints.maxWidth > 400 ? 2 : 1);
        return GridView.count(
          crossAxisCount: count,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 2.5,
          children: [
            _summaryCard(
              'ACTIVE ORDERS',
              _loadingStats ? '—' : NumberFormat('#,##0', 'en_US').format(_activeOrders),
            ),
            _summaryCard(
              'PENDING APPROVAL',
              _loadingStats ? '—' : NumberFormat('#,##0', 'en_US').format(_pendingApproval),
            ),
            _summaryCard(
              'IN TRANSIT',
              _loadingStats ? '—' : NumberFormat('#,##0', 'en_US').format(_inTransit),
            ),
            _summaryCard(
              'DELIVERED TODAY',
              _loadingStats ? '—' : NumberFormat('#,##0', 'en_US').format(_deliveredToday),
            ),
          ],
        );
      },
    );
  }

  Widget _summaryCard(String title, String value) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(11), // Slightly smaller to prevent clipping artifacts
        child: Container(
          decoration: const BoxDecoration(
            border: Border(
              left: BorderSide(color: _primaryColor, width: 4),
            ),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 10,
                  color: _secondaryColor,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: _primaryColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Filters ────────────────────────────────────────────────────────────────
  Widget _buildFilters() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 600;
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: _surfaceColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _secondaryColor.withOpacity(0.2)),
          ),
          child: Flex(
            direction: isWide ? Axis.horizontal : Axis.vertical,
            crossAxisAlignment: isWide
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.stretch,
            children: [
              // Status dropdown
              Expanded(
                flex: isWide ? 1 : 0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('FILTER BY STATUS', style: _labelStyle),
                    const SizedBox(height: 8),
                    _filterBox(
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          isExpanded: true,
                          value: _selectedStatus,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          items:
                              const [
                                    'All Statuses',
                                    'Pending',
                                    'Processing',
                                    'Shipped',
                                    'Delivered',
                                    'Cancelled',
                                  ]
                                  .map(
                                    (v) => DropdownMenuItem(
                                      value: v,
                                      child: Text(
                                        v,
                                        style: const TextStyle(fontSize: 14),
                                      ),
                                    ),
                                  )
                                  .toList(),
                          onChanged: (v) => setState(() {
                            _selectedStatus = v!;
                            _applyStatusFilter();
                          }),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: isWide ? 16 : 0, height: isWide ? 0 : 16),
              // Date picker
              Expanded(
                flex: isWide ? 1 : 0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('ORDER DATE', style: _labelStyle),
                    const SizedBox(height: 8),
                    _filterBox(
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _dateController,
                              readOnly: true,
                              onTap: () => _pickDate(context),
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                hintText: 'Select Date (optional)',
                                hintStyle: TextStyle(fontSize: 14),
                              ),
                            ),
                          ),
                          if (_selectedDate != null)
                            IconButton(
                              icon: const Icon(
                                Icons.close,
                                size: 16,
                                color: _secondaryColor,
                              ),
                              tooltip: 'Clear date',
                              onPressed: _clearDate,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: isWide ? 16 : 0, height: isWide ? 0 : 24),
              // Apply button
              SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _applyFilters,
                  icon: const Icon(Icons.filter_list, size: 18),
                  label: const Text('Apply Filters'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _filterBox({required Widget child}) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: child,
    );
  }

  static const _labelStyle = TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.bold,
    color: _secondaryColor,
    letterSpacing: 1.0,
  );

  // ── Orders Table ───────────────────────────────────────────────────────────
  Widget _buildOrdersTable() {
    if (_loadingOrders) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(48),
          child: CircularProgressIndicator(color: _primaryColor),
        ),
      );
    }

    if (_error != null) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.red.shade200),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.red),
            const SizedBox(width: 12),
            Expanded(
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),
            TextButton(
              onPressed: () => _fetchOrders(date: _selectedDate),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_filteredOrders.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(48),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _secondaryColor.withOpacity(0.2)),
        ),
        child: const Center(
          child: Column(
            children: [
              Icon(Icons.inbox, size: 48, color: _secondaryColor),
              SizedBox(height: 12),
              Text(
                'No orders found.',
                style: TextStyle(
                  color: _secondaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _secondaryColor.withOpacity(0.2)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(
            _surfaceColor.withOpacity(0.5),
          ),
          dataRowMaxHeight: 70,
          dataRowMinHeight: 70,
          columns: const [
            DataColumn(label: Text('WHOLESALER', style: _colHeader)),
            DataColumn(label: Text('RETAILER', style: _colHeader)),
            DataColumn(label: Text('ORDER CODE', style: _colHeader)),
            DataColumn(label: Text('TOTAL (DA)', style: _colHeader)),
            DataColumn(label: Text('STATUS', style: _colHeader)),
          ],
          rows: _filteredOrders.map((o) => _buildDataRow(o)).toList(),
        ),
      ),
    );
  }

  static const _colHeader = TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.bold,
    color: _secondaryColor,
    letterSpacing: 1.2,
  );

  DataRow _buildDataRow(Map<String, dynamic> order) {
    final status = (order['status'] as String?) ?? '';
    final price = (order['total_price'] as num?)?.toDouble() ?? 0.0;
    final priceFormatted =
        NumberFormat('#,##0.00', 'fr_FR').format(price) + ' DA';
    final (statusColor, statusTextColor, hasBorder, borderColor) = _statusStyle(
      status,
    );

    return DataRow(
      cells: [
        DataCell(
          Text(
            order['wholesaler_name'] ?? '—',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: _primaryColor,
            ),
          ),
        ),
        DataCell(
          Text(
            order['retailer_name'] ?? '—',
            style: const TextStyle(color: Color(0xFF59666F)),
          ),
        ),
        DataCell(
          Text(
            order['order_code'] ?? '—',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: _primaryColor,
            ),
          ),
        ),
        DataCell(
          Text(
            priceFormatted,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: _primaryColor,
            ),
          ),
        ),
        DataCell(
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor,
              borderRadius: BorderRadius.circular(16),
              border: hasBorder
                  ? Border.all(
                      color: borderColor ?? _secondaryColor.withOpacity(0.3),
                    )
                  : null,
            ),
            child: Text(
              status.toUpperCase(),
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
                color: statusTextColor,
              ),
            ),
          ),
        ),
      ],
    );
  }

  (Color, Color, bool, Color?) _statusStyle(String status) {
    switch (status.toLowerCase()) {
      case 'delivered':
        return (
          Colors.green.shade50,
          Colors.green.shade700,
          true,
          Colors.green.shade200,
        );
      case 'processing':
      case 'in_transit':
      case 'shipped':
        return (_primaryColor, Colors.white, false, null);
      case 'cancelled':
        return (
          Colors.red.shade50,
          Colors.red.shade700,
          true,
          Colors.red.shade200,
        );
      case 'pending':
      default:
        return (_surfaceColor, _primaryColor, true, null);
    }
  }

  // ── Footer ─────────────────────────────────────────────────────────────────
  Widget _buildFooter() {
    final dateLabel = _selectedDate != null
        ? ' on ${DateFormat('yyyy-MM-dd').format(_selectedDate!)}'
        : '';
    final label = _loadingOrders
        ? 'LOADING…'
        : 'SHOWING ${_filteredOrders.length} ORDERS$dateLabel';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: _surfaceColor.withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: _secondaryColor,
              letterSpacing: 1.0,
            ),
          ),
          TextButton.icon(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh, size: 14, color: _primaryColor),
            label: const Text(
              'Refresh',
              style: TextStyle(
                color: _primaryColor,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
