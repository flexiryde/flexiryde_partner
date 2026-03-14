import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'services/promotion_insights_service.dart';
import 'package:fl_chart/fl_chart.dart';

class PromotionInsightsScreen extends StatelessWidget {
  final Map<String, dynamic> carData;
  const PromotionInsightsScreen({super.key, required this.carData});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Promotion Insights')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: PromotionInsightsService.instance.fetchInsights(
          carData['id'] ?? carData['carId'] ?? '',
        ),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData ||
              snapshot.data == null ||
              snapshot.data!['hasData'] == false) {
            return Center(
              child: Text(
                'Analysis will be shown once enough data is available.',
                style: Theme.of(context).textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
            );
          }
          final data = snapshot.data!;
          return Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${carData['brand']} ${carData['model']}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _metricCard('Views', data['totalViews'].toString()),
                    const SizedBox(width: 16),
                    _metricCard('Clicks', data['totalClicks'].toString()),
                    const SizedBox(width: 16),
                    _metricCard(
                      'View Time',
                      _formatDuration(data['totalViewTime']),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                if ((data['daily'] as List).isNotEmpty)
                  SizedBox(height: 200, child: _buildLineChart(data['daily']))
                else
                  Container(
                    height: 180,
                    color: AppTheme.cardColor,
                    child: const Center(
                      child: Text('Metrics & Charts Placeholder'),
                    ),
                  ),
                const SizedBox(height: 24),
                Text(
                  'Traffic Sources',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                ..._buildTrafficSources(data['trafficSources'] ?? {}),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _metricCard(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.cardColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(fontSize: 13)),
          ],
        ),
      ),
    );
  }

  String _formatDuration(int seconds) {
    final d = Duration(seconds: seconds);
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    return '${twoDigits(d.inHours)}:${twoDigits(d.inMinutes % 60)}:${twoDigits(d.inSeconds % 60)}';
  }

  List<Widget> _buildTrafficSources(Map sources) {
    if (sources.isEmpty) {
      return [
        Text(
          'No traffic data yet.',
          style: const TextStyle(color: Colors.grey),
        ),
      ];
    }
    final total = sources.values.fold<int>(0, (a, b) => a + (b as int));
    return sources.entries.map<Widget>((e) {
      final percent =
          total > 0
              ? ((e.value as int) / total * 100).toStringAsFixed(1)
              : '0.0';
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.0),
        child: Row(
          children: [
            SizedBox(width: 80, child: Text(e.key)),
            Expanded(
              child: LinearProgressIndicator(
                value: total > 0 ? (e.value as int) / total : 0,
                backgroundColor: AppTheme.surfaceColor,
                color: AppTheme.accentColor,
                minHeight: 8,
              ),
            ),
            const SizedBox(width: 8),
            Text('$percent%'),
          ],
        ),
      );
    }).toList();
  }

  Widget _buildLineChart(List daily) {
    if (daily.isEmpty) return const SizedBox.shrink();
    final spots = <FlSpot>[];
    final labels = <String>[];
    for (int i = 0; i < daily.length; i++) {
      final day = daily[i];
      spots.add(FlSpot(i.toDouble(), (day['views'] as int).toDouble()));
      labels.add(day['date'].toString().substring(5)); // MM-DD
    }
    return LineChart(
      LineChartData(
        gridData: FlGridData(show: true),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: true, reservedSize: 32),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= labels.length) {
                  return const SizedBox.shrink();
                }
                return Text(labels[idx], style: const TextStyle(fontSize: 10));
              },
              interval: (labels.length / 6).ceilToDouble().clamp(
                1,
                double.infinity,
              ),
            ),
          ),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: true),
        minY: 0,
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: AppTheme.accentColor,
            barWidth: 3,
            dotData: FlDotData(show: false),
          ),
        ],
      ),
    );
  }
}
