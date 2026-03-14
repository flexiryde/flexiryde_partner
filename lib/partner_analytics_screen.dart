// ignore_for_file: use_build_context_synchronously, unused_import, deprecated_member_use, avoid_types_as_parameter_names

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'services/subscription_service.dart';
import 'services/order_service.dart';
import 'models/unified_booking_model.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:responsive_builder/responsive_builder.dart';

class PartnerAnalyticsScreen extends StatefulWidget {
  const PartnerAnalyticsScreen({super.key});

  @override
  State<PartnerAnalyticsScreen> createState() => _PartnerAnalyticsScreenState();
}

class _PartnerAnalyticsScreenState extends State<PartnerAnalyticsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  bool _hasEliteProAccess = false;

  // Analytics data
  Map<String, dynamic> _orderStats = {};
  List<Map<String, dynamic>> _earningsData = [];
  List<Map<String, dynamic>> _peakHoursData = [];
  List<Map<String, dynamic>> _topLocations = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _checkEliteProAccess();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _checkEliteProAccess() async {
    try {
      final hasAccess = await SubscriptionService.hasEliteProBenefits();
      if (!hasAccess) {
        _showEliteProRequiredDialog();
        return;
      }

      setState(() => _hasEliteProAccess = true);
      await _loadAnalyticsData();
    } catch (e) {
      _showErrorSnackBar('Error checking ElitePro access: $e');
    }
  }

  Future<void> _loadAnalyticsData() async {
    setState(() => _isLoading = true);

    try {
      // Load booking statistics using unified model
      final stats = await OrderService.getPartnerBookingStats();

      // Generate sample analytics data (in a real app, this would come from your backend)
      final earningsData = _generateEarningsData();
      final peakHoursData = _generatePeakHoursData();
      final topLocations = _generateTopLocations();

      setState(() {
        _orderStats = stats;
        _earningsData = earningsData;
        _peakHoursData = peakHoursData;
        _topLocations = topLocations;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showErrorSnackBar('Error loading analytics: $e');
    }
  }

  List<Map<String, dynamic>> _generateEarningsData() {
    final now = DateTime.now();
    final data = <Map<String, dynamic>>[];

    for (int i = 29; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final earnings = 5000 + (DateTime.now().millisecondsSinceEpoch % 3000);
      data.add({
        'date': date,
        'earnings': earnings.toDouble(),
        'trips': 2 + (DateTime.now().millisecondsSinceEpoch % 5),
      });
    }

    return data;
  }

  List<Map<String, dynamic>> _generatePeakHoursData() {
    final data = <Map<String, dynamic>>[];
    final hours = [
      '6AM',
      '8AM',
      '10AM',
      '12PM',
      '2PM',
      '4PM',
      '6PM',
      '8PM',
      '10PM',
    ];

    for (int i = 0; i < hours.length; i++) {
      final requests =
          5 + (i * 2) + (DateTime.now().millisecondsSinceEpoch % 10);
      data.add({
        'hour': hours[i],
        'requests': requests,
        'earnings': requests * 1500.0,
      });
    }

    return data;
  }

  List<Map<String, dynamic>> _generateTopLocations() {
    return [
      {'location': 'Lagos Airport', 'trips': 45, 'earnings': 67500.0},
      {'location': 'Victoria Island', 'trips': 32, 'earnings': 48000.0},
      {'location': 'Ikeja', 'trips': 28, 'earnings': 42000.0},
      {'location': 'Lekki', 'trips': 25, 'earnings': 37500.0},
      {'location': 'Surulere', 'trips': 20, 'earnings': 30000.0},
    ];
  }

  void _showEliteProRequiredDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => AlertDialog(
            backgroundColor: const Color(0xFF1D1D1D),
            title: Row(
              children: [
                const Icon(Icons.star, color: Color(0xFFFFD700), size: 32),
                const SizedBox(width: 12),
                const Text(
                  'ElitePro Required',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            content: const Text(
              'Advanced analytics are exclusive to ElitePro partners. Upgrade to ElitePro to access detailed performance insights, earnings breakdowns, and strategic data.',
              style: TextStyle(color: Colors.white70),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text(
                  'Cancel',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  Navigator.pushNamed(context, '/subscription');
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFD700),
                  foregroundColor: Colors.black,
                ),
                child: const Text('Upgrade to ElitePro'),
              ),
            ],
          ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasEliteProAccess) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: const Text(
            'Analytics',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
        body: const Center(
          child: Text(
            'ElitePro access required',
            style: TextStyle(color: Colors.white70),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Analytics',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _loadAnalyticsData,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFFFFD700),
          labelColor: Colors.white,
          unselectedLabelColor: Colors.grey,
          tabs: const [
            Tab(text: 'Overview'),
            Tab(text: 'Earnings'),
            Tab(text: 'Peak Hours'),
            Tab(text: 'Locations'),
          ],
        ),
      ),
      body:
          _isLoading
              ? const Center(
                child: CircularProgressIndicator(color: Colors.white),
              )
              : TabBarView(
                controller: _tabController,
                children: [
                  _buildOverviewTab(),
                  _buildEarningsTab(),
                  _buildPeakHoursTab(),
                  _buildLocationsTab(),
                ],
              ),
    );
  }

  Widget _buildOverviewTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStatsGrid(),
          const SizedBox(height: 24),
          _buildRecentActivity(),
        ],
      ),
    );
  }

  Widget _buildStatsGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.5,
      children: [
        _buildStatCard(
          'Total Earnings',
          '₦${NumberFormat('#,##0').format(_orderStats['totalEarnings'] ?? 0)}',
          Icons.attach_money,
          Colors.green,
        ),
        _buildStatCard(
          'Total Trips',
          '${_orderStats['completedOrders'] ?? 0}',
          Icons.directions_car,
          Colors.blue,
        ),
        _buildStatCard(
          'Active Orders',
          '${_orderStats['activeOrders'] ?? 0}',
          Icons.pending,
          Colors.orange,
        ),
        _buildStatCard('Rating', '4.8', Icons.star, const Color(0xFFFFD700)),
      ],
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1D1D1D),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 24),
              const Spacer(),
              Icon(Icons.trending_up, color: Colors.green, size: 16),
            ],
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentActivity() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Recent Activity',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF1D1D1D),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              _buildActivityItem(
                'Trip completed',
                'Lagos Airport → Victoria Island',
                '₦15,000',
                '2 hours ago',
              ),
              const Divider(color: Colors.white24, height: 32),
              _buildActivityItem(
                'New booking',
                'Ikeja → Lekki',
                '₦12,500',
                '4 hours ago',
              ),
              const Divider(color: Colors.white24, height: 32),
              _buildActivityItem(
                'Payment received',
                'Weekly payout',
                '₦45,000',
                '1 day ago',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActivityItem(
    String title,
    String subtitle,
    String amount,
    String time,
  ) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.grey[800],
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Icon(
            Icons.directions_car,
            color: Colors.white,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              amount,
              style: const TextStyle(
                color: Colors.green,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              time,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEarningsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildEarningsChart(),
          const SizedBox(height: 24),
          _buildEarningsBreakdown(),
        ],
      ),
    );
  }

  Widget _buildEarningsChart() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1D1D1D),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Earnings Trend (Last 30 Days)',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: _buildSimpleChart(
              _earningsData.map((e) => e['earnings'] as double).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSimpleChart(List<double> data) {
    if (data.isEmpty) return const SizedBox.shrink();

    final maxValue = data.reduce((a, b) => a > b ? a : b);
    final minValue = data.reduce((a, b) => a < b ? a : b);
    final range = maxValue - minValue;

    return CustomPaint(
      size: const Size(double.infinity, 200),
      painter: ChartPainter(data, range, minValue),
    );
  }

  Widget _buildEarningsBreakdown() {
    final totalEarnings = _earningsData.fold<double>(
      0,
      (sum, item) => sum + (item['earnings'] as double),
    );
    final totalTrips = _earningsData.fold<int>(
      0,
      (sum, item) => sum + (item['trips'] as int),
    );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1D1D1D),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Earnings Breakdown',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          _buildBreakdownRow(
            'Total Earnings',
            '₦${NumberFormat('#,##0').format(totalEarnings)}',
          ),
          _buildBreakdownRow('Total Trips', '$totalTrips'),
          _buildBreakdownRow(
            'Average per Trip',
            '₦${NumberFormat('#,##0').format(totalEarnings / totalTrips)}',
          ),
          _buildBreakdownRow('Commission Rate', '10% (ElitePro)'),
        ],
      ),
    );
  }

  Widget _buildBreakdownRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70)),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeakHoursTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildPeakHoursChart(),
          const SizedBox(height: 24),
          _buildPeakHoursList(),
        ],
      ),
    );
  }

  Widget _buildPeakHoursChart() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1D1D1D),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Peak Hours Analysis',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(height: 200, child: _buildBarChart(_peakHoursData)),
        ],
      ),
    );
  }

  Widget _buildBarChart(List<Map<String, dynamic>> data) {
    final maxRequests = data
        .map((e) => e['requests'] as int)
        .reduce((a, b) => a > b ? a : b);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children:
          data.map((item) {
            final height = (item['requests'] as int) / maxRequests * 150;
            return Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Container(
                  width: 30,
                  height: height,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFD700),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  item['hour'] as String,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            );
          }).toList(),
    );
  }

  Widget _buildPeakHoursList() {
    final sortedData = List<Map<String, dynamic>>.from(_peakHoursData)
      ..sort((a, b) => (b['requests'] as int).compareTo(a['requests'] as int));

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1D1D1D),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Top Peak Hours',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          ...sortedData
              .take(5)
              .map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${item['hour']}',
                        style: const TextStyle(color: Colors.white),
                      ),
                      Text(
                        '${item['requests']} requests • ₦${NumberFormat('#,##0').format(item['earnings'])}',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Widget _buildLocationsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLocationsMap(),
          const SizedBox(height: 24),
          _buildTopLocationsList(),
        ],
      ),
    );
  }

  Widget _buildLocationsMap() {
    return Container(
      height: 200,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1D1D1D),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'High-Demand Areas',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey[900],
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Center(
                child: Text(
                  'Interactive Map\n(Coming Soon)',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopLocationsList() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1D1D1D),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Top Locations',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          ..._topLocations.map(
            (location) => Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.grey[800],
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(
                      Icons.location_on,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          location['location'] as String,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${location['trips']} trips',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '₦${NumberFormat('#,##0').format(location['earnings'])}',
                    style: const TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ChartPainter extends CustomPainter {
  final List<double> data;
  final double range;
  final double minValue;

  ChartPainter(this.data, this.range, this.minValue);

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final paint =
        Paint()
          ..color = const Color(0xFFFFD700)
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke;

    final path = Path();
    final width = size.width / (data.length - 1);
    final height = size.height;

    for (int i = 0; i < data.length; i++) {
      final x = i * width;
      final normalizedValue = range > 0 ? (data[i] - minValue) / range : 0.5;
      final y = height - (normalizedValue * height);

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
