import 'package:auth_test/services/auth_session.dart';
import 'package:auth_test/theme/premium_theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../OrderTracking/FoodTrackingPage.dart';

class FoodOrdersPage extends StatefulWidget {
  const FoodOrdersPage({Key? key}) : super(key: key);

  @override
  State<FoodOrdersPage> createState() => _FoodOrdersPageState();
}

class _FoodOrdersPageState extends State<FoodOrdersPage>
    with SingleTickerProviderStateMixin {
  final _firestore = FirebaseFirestore.instance;

  String? _phoneNumber;
  bool _isLoading = true;
  List<Map<String, dynamic>> _activeOrders = [];
  List<Map<String, dynamic>> _completedOrders = [];
  late TabController _tabController;

  final Map<String, Color> _statusColors = {
    'confirmed': PremiumTheme.info,
    'preparing': PremiumTheme.accent,
    'out_for_delivery': const Color(0xFFB670FF),
    'delivered': PremiumTheme.success,
  };

  final Map<String, IconData> _statusIcons = {
    'confirmed': Icons.check_circle_outline,
    'preparing': Icons.soup_kitchen_outlined,
    'out_for_delivery': Icons.delivery_dining,
    'delivered': Icons.verified_rounded,
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _init();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    final phone = AuthSession.currentUserDocId;
    if (phone == null || phone.isEmpty) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }
    setState(() => _phoneNumber = phone);
    await _fetchOrders(phone);
  }

  Future<void> _fetchOrders([String? phone]) async {
    phone ??= _phoneNumber;
    if (phone == null) return;

    setState(() => _isLoading = true);
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(phone)
          .collection('Orders')
          .orderBy('createdAt', descending: true)
          .get();

      final active = <Map<String, dynamic>>[];
      final completed = <Map<String, dynamic>>[];

      for (final doc in snapshot.docs) {
        final data = Map<String, dynamic>.from(doc.data());
        data['_docId'] = doc.id;
        final status = (data['orderStatus'] ?? 'confirmed').toString().toLowerCase();
        if (status == 'delivered') {
          completed.add(data);
        } else {
          active.add(data);
        }
      }

      if (!mounted) return;
      setState(() {
        _activeOrders = active;
        _completedOrders = completed;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  void _openTracking(Map<String, dynamic> order) {
    final orderId = order['orderId']?.toString() ?? order['_docId']?.toString() ?? '';
    final amount = (order['totalAmount'] ?? order['amount'] ?? 0) as num;
    if (orderId.isEmpty) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FoodOrderTrackingPage(orderId: orderId, amount: amount.toInt()),
      ),
    ).then((_) => _fetchOrders());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PremiumTheme.bg,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopShell(),
            _buildSummaryStrip(),
            _buildTabs(),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(PremiumTheme.accent),
                      ),
                    )
                  : TabBarView(
                      controller: _tabController,
                      children: [
                        _buildOrderList(_activeOrders, active: true),
                        _buildOrderList(_completedOrders, active: false),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopShell() {
    return Container(
      margin: const EdgeInsets.fromLTRB(18, 16, 18, 12),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: PremiumTheme.heroBgGradient,
        boxShadow: PremiumTheme.heroShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              gradient: PremiumTheme.accentGradient,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(Icons.receipt_long_rounded, color: Colors.white),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your orders', style: PremiumTheme.titleStyle(size: 24)),
                const SizedBox(height: 6),
                Text(
                  'Track food deliveries and completed purchases in one place.',
                  style: PremiumTheme.bodyStyle(size: 12),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _fetchOrders,
            style: IconButton.styleFrom(
              backgroundColor: PremiumTheme.border,
              foregroundColor: PremiumTheme.text,
            ),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryStrip() {
    return Container(
      margin: const EdgeInsets.fromLTRB(18, 0, 18, 12),
      child: Row(
        children: [
          Expanded(child: _metricCard('Active', _activeOrders.length, PremiumTheme.accent)),
          const SizedBox(width: 12),
          Expanded(child: _metricCard('Delivered', _completedOrders.length, PremiumTheme.success)),
        ],
      ),
    );
  }

  Widget _metricCard(String label, int count, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: PremiumTheme.cardDecoration(radius: BorderRadius.circular(22)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: PremiumTheme.bodyStyle(size: 12)),
          const SizedBox(height: 10),
          Text(
            '$count',
            style: GoogleFonts.poppins(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabs() {
    return Container(
      margin: const EdgeInsets.fromLTRB(18, 0, 18, 10),
      padding: const EdgeInsets.all(4),
      decoration: PremiumTheme.cardDecoration(radius: BorderRadius.circular(20)),
      child: TabBar(
        controller: _tabController,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          gradient: PremiumTheme.accentGradient,
          borderRadius: BorderRadius.circular(16),
        ),
        dividerColor: Colors.transparent,
        labelColor: Colors.white,
        unselectedLabelColor: PremiumTheme.muted,
        labelStyle: PremiumTheme.bodyStyle(
          size: 12,
          weight: FontWeight.w700,
          color: Colors.white,
        ),
        unselectedLabelStyle: PremiumTheme.bodyStyle(
          size: 12,
          weight: FontWeight.w600,
        ),
        tabs: [
          Tab(text: 'Active (${_activeOrders.length})'),
          Tab(text: 'Delivered (${_completedOrders.length})'),
        ],
      ),
    );
  }

  Widget _buildOrderList(List<Map<String, dynamic>> orders, {required bool active}) {
    if (orders.isEmpty) {
      return _buildEmptyState(
        active ? 'No active orders' : 'No delivered orders',
        active
            ? 'Fresh orders will appear here as soon as checkout is complete.'
            : 'Completed orders will appear here once delivery is done.',
      );
    }

    return RefreshIndicator(
      color: PremiumTheme.accent,
      onRefresh: () => _fetchOrders(),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 36),
        itemCount: orders.length,
        itemBuilder: (_, index) => _buildOrderCard(orders[index]),
      ),
    );
  }

  Widget _buildOrderCard(Map<String, dynamic> order) {
    final orderId = (order['orderId'] ?? order['_docId'] ?? '').toString();
    final status = (order['orderStatus'] ?? 'confirmed').toString().toLowerCase();
    final amount = (order['totalAmount'] ?? order['amount'] ?? 0) as num;
    final items = order['items'] as List<dynamic>? ?? [];
    final statusColor = _statusColors[status] ?? PremiumTheme.muted;
    final statusIcon = _statusIcons[status] ?? Icons.help_outline_rounded;

    String date = '';
    final raw = order['createdAt'] ?? order['updatedAt'];
    if (raw is Timestamp) {
      date = DateFormat('dd MMM, hh:mm a').format(raw.toDate());
    }

    return GestureDetector(
      onTap: () => _openTracking(order),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: PremiumTheme.cardDecoration(radius: BorderRadius.circular(24)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(statusIcon, color: statusColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '#${orderId.length > 12 ? orderId.substring(0, 12) : orderId}',
                        style: PremiumTheme.titleStyle(size: 15),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        date.isEmpty ? 'Date unavailable' : date,
                        style: PremiumTheme.bodyStyle(size: 11),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    _statusLabel(status),
                    style: PremiumTheme.bodyStyle(
                      size: 10,
                      weight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            if (items.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                items
                    .take(2)
                    .map((item) => (item as Map)['name']?.toString() ?? 'Item')
                    .join(', ') +
                    (items.length > 2 ? ' +${items.length - 2} more' : ''),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: PremiumTheme.bodyStyle(size: 12),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total paid', style: PremiumTheme.bodyStyle(size: 11)),
                    const SizedBox(height: 4),
                    Text(
                      'Rs ${amount.toInt()}',
                      style: PremiumTheme.titleStyle(
                        size: 18,
                        color: PremiumTheme.accentSoft,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                ElevatedButton.icon(
                  onPressed: () => _openTracking(order),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PremiumTheme.accent,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                  label: Text(
                    'View',
                    style: PremiumTheme.bodyStyle(
                      size: 12,
                      weight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(String title, String subtitle) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: PremiumTheme.cardDecoration(radius: BorderRadius.circular(26)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  gradient: PremiumTheme.accentGradient,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Icon(Icons.receipt_long_outlined, color: Colors.white, size: 30),
              ),
              const SizedBox(height: 18),
              Text(title, style: PremiumTheme.titleStyle(size: 18)),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: PremiumTheme.bodyStyle(size: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'confirmed':
        return 'Confirmed';
      case 'preparing':
        return 'Preparing';
      case 'out_for_delivery':
        return 'Out for delivery';
      case 'delivered':
        return 'Delivered';
      default:
        return status.replaceAll('_', ' ');
    }
  }
}
