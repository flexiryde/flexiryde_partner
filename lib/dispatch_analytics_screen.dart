// ignore_for_file: deprecated_member_use, unnecessary_const, unused_import

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'services/dispatch_service.dart';
import 'services/subscription_service.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:responsive_builder/responsive_builder.dart';

class DispatchAnalyticsScreen extends StatefulWidget {
  const DispatchAnalyticsScreen({super.key});

  @override
  State<DispatchAnalyticsScreen> createState() =>
      _DispatchAnalyticsScreenState();
}

class _DispatchAnalyticsScreenState extends State<DispatchAnalyticsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  bool _hasEliteProAccess = false;
  Map<String, dynamic> _dispatchStats = {};

  // Analytics data
  List<Map<String, dynamic>> _priorityData = [];
  List<Map<String, dynamic>> _rideValueData = [];
  List<Map<String, dynamic>> _responseTimeData = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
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
      await _loadDispatchData();
    } catch (e) {
      _showErrorSnackBar('Error checking ElitePro access: $e');
    }
  }

  Future<void> _loadDispatchData() async {
    setState(() => _isLoading = true);

    try {
      // Load dispatch statistics
      final stats = await DispatchService.getDispatchStats();

      // Generate sample analytics data
      final priorityData = _generatePriorityData();
      final rideValueData = _generateRideValueData();
      final responseTimeData = _generateResponseTimeData();

      setState(() {
        _dispatchStats = stats;
        _priorityData = priorityData;
        _rideValueData = rideValueData;
        _responseTimeData = responseTimeData;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showErrorSnackBar('Error loading dispatch data: $e');
    }
  }

  List<Map<String, dynamic>> _generatePriorityData() {
    return [
      {
        'category': 'ElitePro Priority',
        'percentage': 85.0,
        'color': const Color(0xFFFFD700),
      },
      {
        'category': 'Distance Priority',
        'percentage': 65.0,
        'color': Colors.blue,
      },
      {
        'category': 'Rating Priority',
        'percentage': 78.0,
        'color': Colors.green,
      },
      {
        'category': 'Availability Priority',
        'percentage': 72.0,
        'color': Colors.orange,
      },
      {
        'category': 'Ride Value Priority',
        'percentage': 90.0,
        'color': Colors.purple,
      },
    ];
  }

  List<Map<String, dynamic>> _generateRideValueData() {
    return [
      {'value': 'Premium (₦50k+)', 'count': 45, 'eliteProCount': 38},
      {'value': 'High (₦25k-50k)', 'count': 120, 'eliteProCount': 95},
      {'value': 'Medium (₦10k-25k)', 'count': 280, 'eliteProCount': 180},
      {'value': 'Standard (<₦10k)', 'count': 450, 'eliteProCount': 220},
    ];
  }

  List<Map<String, dynamic>> _generateResponseTimeData() {
    return [
      {'hour': '6AM', 'elitePro': 2.5, 'standard': 4.2},
      {'hour': '8AM', 'elitePro': 1.8, 'standard': 3.5},
      {'hour': '10AM', 'elitePro': 2.1, 'standard': 3.8},
      {'hour': '12PM', 'elitePro': 1.5, 'standard': 3.2},
      {'hour': '2PM', 'elitePro': 2.3, 'standard': 4.0},
      {'hour': '4PM', 'elitePro': 1.9, 'standard': 3.6},
      {'hour': '6PM', 'elitePro': 2.7, 'standard': 4.5},
      {'hour': '8PM', 'elitePro': 2.0, 'standard': 3.9},
    ];
  }

  void _showEliteProRequiredDialog() {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => AlertDialog(
            backgroundColor: theme.dialogBackgroundColor,
            title: Row(
              children: [
                Icon(Icons.star, color: colorScheme.primary, size: 32),
                const SizedBox(width: 12),
                Text(
                  'ElitePro Required',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: theme.textTheme.bodyLarge?.color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            content: Text(
              'Dispatch analytics are exclusive to ElitePro partners. Upgrade to ElitePro to access priority dispatch insights and performance metrics.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.textTheme.bodySmall?.color,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  'Cancel',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.textTheme.bodySmall?.color,
                  ),
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  Navigator.pushNamed(context, '/subscription');
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: colorScheme.primary,
                  foregroundColor: colorScheme.onPrimary,
                ),
                child: const Text('Upgrade to ElitePro'),
              ),
            ],
          ),
    );
  }

  void _showErrorSnackBar(String message) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onError,
          ),
        ),
        backgroundColor: colorScheme.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    if (!_hasEliteProAccess) {
      return Scaffold(
        backgroundColor: colorScheme.background,
        appBar: AppBar(
          backgroundColor: colorScheme.background,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: theme.iconTheme.color),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text(
            'Dispatch Analytics',
            style: theme.textTheme.titleLarge?.copyWith(
              color: theme.textTheme.bodyLarge?.color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        body: Center(
          child: Text(
            'ElitePro access required',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.textTheme.bodySmall?.color,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: colorScheme.background,
      appBar: AppBar(
        backgroundColor: colorScheme.background,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.iconTheme.color),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Dispatch Analytics',
          style: theme.textTheme.titleLarge?.copyWith(
            color: theme.textTheme.bodyLarge?.color,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _loadDispatchData,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFFFFD700),
          labelColor: Colors.white,
          unselectedLabelColor: Colors.grey,
          tabs: const [
            Tab(text: 'Overview'),
            Tab(text: 'Priority'),
            Tab(text: 'Performance'),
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
                  _buildPriorityTab(),
                  _buildPerformanceTab(),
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
          _buildPriorityChart(),
          const SizedBox(height: 24),
          _buildRecentDispatchActivity(),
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
          'Total Rides',
          '${_dispatchStats['totalRides'] ?? 0}',
          Icons.directions_car,
          Colors.blue,
        ),
        _buildStatCard(
          'ElitePro Rides',
          '${_dispatchStats['eliteProRides'] ?? 0}',
          Icons.star,
          const Color(0xFFFFD700),
        ),
        _buildStatCard(
          'High-Value Rides',
          '${_dispatchStats['highValueRides'] ?? 0}',
          Icons.attach_money,
          Colors.green,
        ),
        _buildStatCard(
          'ElitePro High-Value',
          '${_dispatchStats['eliteProHighValueRides'] ?? 0}',
          Icons.trending_up,
          Colors.purple,
        ),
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

  Widget _buildPriorityChart() {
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
            'Priority Dispatch Performance',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: 100,
                barTouchData: BarTouchData(enabled: false),
                titlesData: FlTitlesData(
                  show: true,
                  rightTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (double value, TitleMeta meta) {
                        const style = TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                        );
                        return Text(
                          _priorityData[value.toInt()]['category']
                              .toString()
                              .split(' ')
                              .first,
                          style: style,
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      getTitlesWidget: (double value, TitleMeta meta) {
                        const style = TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                        );
                        return Text('${value.toInt()}%', style: style);
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups:
                    _priorityData.asMap().entries.map((entry) {
                      return BarChartGroupData(
                        x: entry.key,
                        barRods: [
                          BarChartRodData(
                            toY: entry.value['percentage'],
                            color: entry.value['color'],
                            width: 20,
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(4),
                              topRight: Radius.circular(4),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                gridData: FlGridData(
                  show: true,
                  horizontalInterval: 25,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(color: Colors.grey[800]!, strokeWidth: 1);
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentDispatchActivity() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Recent Dispatch Activity',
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
                'Premium ride assigned',
                'Lagos Airport → Victoria Island',
                'ElitePro Partner',
                '2 min ago',
              ),
              const Divider(color: Colors.white24, height: 32),
              _buildActivityItem(
                'High-value ride priority',
                'Ikeja → Lekki',
                'ElitePro Partner',
                '5 min ago',
              ),
              const Divider(color: Colors.white24, height: 32),
              _buildActivityItem(
                'Standard ride assigned',
                'Surulere → Yaba',
                'Standard Partner',
                '8 min ago',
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
    String partner,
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
          child: const Icon(Icons.local_taxi, color: Colors.white, size: 20),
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
              partner,
              style: const TextStyle(
                color: const Color(0xFFFFD700),
                fontWeight: FontWeight.bold,
                fontSize: 12,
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

  Widget _buildPriorityTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildRideValueChart(),
          const SizedBox(height: 24),
          _buildPriorityBreakdown(),
        ],
      ),
    );
  }

  Widget _buildRideValueChart() {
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
            'Ride Value Distribution',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: 500,
                barTouchData: BarTouchData(enabled: false),
                titlesData: FlTitlesData(
                  show: true,
                  rightTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (double value, TitleMeta meta) {
                        const style = TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.bold,
                          fontSize: 8,
                        );
                        return Text(
                          _rideValueData[value.toInt()]['value']
                              .toString()
                              .split(' ')
                              .first,
                          style: style,
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      getTitlesWidget: (double value, TitleMeta meta) {
                        const style = TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                        );
                        return Text(value.toInt().toString(), style: style);
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups:
                    _rideValueData.asMap().entries.map((entry) {
                      final data = entry.value;
                      return BarChartGroupData(
                        x: entry.key,
                        barRods: [
                          BarChartRodData(
                            toY: data['count'].toDouble(),
                            color: Colors.grey[600]!,
                            width: 15,
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(2),
                              topRight: Radius.circular(2),
                            ),
                          ),
                          BarChartRodData(
                            toY: data['eliteProCount'].toDouble(),
                            color: const Color(0xFFFFD700),
                            width: 15,
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(2),
                              topRight: Radius.circular(2),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                gridData: FlGridData(
                  show: true,
                  horizontalInterval: 100,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(color: Colors.grey[800]!, strokeWidth: 1);
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(width: 12, height: 12, color: Colors.grey[600]),
              const SizedBox(width: 8),
              const Text(
                'Total',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(width: 24),
              Container(width: 12, height: 12, color: const Color(0xFFFFD700)),
              const SizedBox(width: 8),
              const Text(
                'ElitePro',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPriorityBreakdown() {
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
            'Priority Factors Breakdown',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          _buildBreakdownRow('ElitePro Status', '40%', 'Primary factor'),
          _buildBreakdownRow('Distance to Pickup', '25%', 'Proximity priority'),
          _buildBreakdownRow('Partner Rating', '15%', 'Quality assurance'),
          _buildBreakdownRow('Availability', '10%', 'Response readiness'),
          _buildBreakdownRow('Ride Value', '10%', 'Revenue optimization'),
        ],
      ),
    );
  }

  Widget _buildBreakdownRow(String factor, String weight, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              factor,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            flex: 1,
            child: Text(
              weight,
              style: const TextStyle(
                color: const Color(0xFFFFD700),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              description,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPerformanceTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildResponseTimeChart(),
          const SizedBox(height: 24),
          _buildPerformanceMetrics(),
        ],
      ),
    );
  }

  Widget _buildResponseTimeChart() {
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
            'Response Time Comparison',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: true,
                  horizontalInterval: 1,
                  verticalInterval: 1,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(color: Colors.grey[800]!, strokeWidth: 1);
                  },
                  getDrawingVerticalLine: (value) {
                    return FlLine(color: Colors.grey[800]!, strokeWidth: 1);
                  },
                ),
                titlesData: FlTitlesData(
                  show: true,
                  rightTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      interval: 1,
                      getTitlesWidget: (double value, TitleMeta meta) {
                        const style = TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                        );
                        return Text(
                          _responseTimeData[value.toInt()]['hour'],
                          style: style,
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      getTitlesWidget: (double value, TitleMeta meta) {
                        const style = TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                        );
                        return Text('${value.toInt()}m', style: style);
                      },
                      reservedSize: 42,
                    ),
                  ),
                ),
                borderData: FlBorderData(
                  show: true,
                  border: Border.all(color: Colors.grey[800]!),
                ),
                minX: 0,
                maxX: 7,
                minY: 0,
                maxY: 5,
                lineBarsData: [
                  LineChartBarData(
                    spots:
                        _responseTimeData.asMap().entries.map((entry) {
                          return FlSpot(
                            entry.key.toDouble(),
                            entry.value['elitePro'],
                          );
                        }).toList(),
                    isCurved: true,
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFFD700), Color(0xFFFFA500)],
                    ),
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) {
                        return FlDotCirclePainter(
                          radius: 3,
                          color: const Color(0xFFFFD700),
                          strokeWidth: 2,
                          strokeColor: Colors.white,
                        );
                      },
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFFFFD700).withValues(alpha: 0.3),
                          const Color(0xFFFFD700).withValues(alpha: 0.1),
                        ],
                      ),
                    ),
                  ),
                  LineChartBarData(
                    spots:
                        _responseTimeData.asMap().entries.map((entry) {
                          return FlSpot(
                            entry.key.toDouble(),
                            entry.value['standard'],
                          );
                        }).toList(),
                    isCurved: true,
                    gradient: const LinearGradient(
                      colors: [Colors.grey, Colors.grey],
                    ),
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) {
                        return FlDotCirclePainter(
                          radius: 3,
                          color: Colors.grey,
                          strokeWidth: 2,
                          strokeColor: Colors.white,
                        );
                      },
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [
                          Colors.grey.withValues(alpha: 0.3),
                          Colors.grey.withValues(alpha: 0.1),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(width: 12, height: 12, color: const Color(0xFFFFD700)),
              const SizedBox(width: 8),
              const Text(
                'ElitePro',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(width: 24),
              Container(width: 12, height: 12, color: Colors.grey),
              const SizedBox(width: 8),
              const Text(
                'Standard',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPerformanceMetrics() {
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
            'Performance Metrics',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          _buildMetricRow(
            'ElitePro Ride %',
            '${_dispatchStats['eliteProRidePercentage']?.toStringAsFixed(1) ?? '0.0'}%',
          ),
          _buildMetricRow(
            'High-Value Ride %',
            '${_dispatchStats['highValueRidePercentage']?.toStringAsFixed(1) ?? '0.0'}%',
          ),
          _buildMetricRow(
            'ElitePro High-Value %',
            '${_dispatchStats['eliteProHighValuePercentage']?.toStringAsFixed(1) ?? '0.0'}%',
          ),
          _buildMetricRow('Average Response Time', '2.1 minutes'),
          _buildMetricRow('Priority Success Rate', '92.5%'),
        ],
      ),
    );
  }

  Widget _buildMetricRow(String label, String value) {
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
}
