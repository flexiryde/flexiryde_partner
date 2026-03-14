// ignore_for_file: avoid_types_as_parameter_names, avoid_print

import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AnalyticsService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Get partner analytics data
  static Future<Map<String, dynamic>> getPartnerAnalytics() async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      final partnerId = user.uid;
      final now = DateTime.now();
      final thirtyDaysAgo = now.subtract(const Duration(days: 30));

      // Get orders for the last 30 days
      final ordersQuery =
          await _firestore
              .collection('orders')
              .where('partnerId', isEqualTo: partnerId)
              .where('createdAt', isGreaterThanOrEqualTo: thirtyDaysAgo)
              .get();

      final orders = ordersQuery.docs;

      // Calculate earnings data
      final earningsData = _calculateEarningsData(orders, now);

      // Calculate peak hours data
      final peakHoursData = _calculatePeakHoursData(orders);

      // Calculate top locations
      final topLocations = _calculateTopLocations(orders);

      // Calculate weekly data
      final weeklyData = _calculateWeeklyData(orders, now);

      return {
        'earningsData': earningsData,
        'peakHoursData': peakHoursData,
        'topLocations': topLocations,
        'weeklyData': weeklyData,
        'totalEarnings': orders.fold<double>(
          0,
          (sum, doc) => sum + (doc.data()['amount'] ?? 0),
        ),
        'totalTrips': orders.length,
        'activeOrders':
            orders.where((doc) => doc.data()['status'] == 'active').length,
      };
    } catch (e) {
      // Return sample data if there's an error
      return _getSampleAnalyticsData();
    }
  }

  static List<Map<String, dynamic>> _calculateEarningsData(
    List<QueryDocumentSnapshot> orders,
    DateTime now,
  ) {
    final data = <Map<String, dynamic>>[];

    for (int i = 29; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final dayStart = DateTime(date.year, date.month, date.day);
      final dayEnd = dayStart.add(const Duration(days: 1));

      final dayOrders =
          orders.where((order) {
            final orderData = order.data() as Map<String, dynamic>?;
            final createdAt = orderData?['createdAt'] as Timestamp?;
            if (createdAt == null) return false;
            final orderDate = createdAt.toDate();
            return orderDate.isAfter(dayStart) && orderDate.isBefore(dayEnd);
          }).toList();

      final earnings = dayOrders.fold<double>(0, (sum, order) {
        final orderData = order.data() as Map<String, dynamic>?;
        return sum + (orderData?['amount'] ?? 0);
      });
      final trips = dayOrders.length;

      data.add({'date': date, 'earnings': earnings, 'trips': trips});
    }

    return data;
  }

  static List<Map<String, dynamic>> _calculatePeakHoursData(
    List<QueryDocumentSnapshot> orders,
  ) {
    final hourCounts = List<int>.filled(24, 0);
    final hourEarnings = List<double>.filled(24, 0);

    for (final order in orders) {
      final orderData = order.data() as Map<String, dynamic>?;
      if (orderData == null) continue;

      final createdAt = orderData['createdAt'] as Timestamp?;
      if (createdAt == null) continue;

      final orderDate = createdAt.toDate();
      final hour = orderDate.hour;
      hourCounts[hour]++;
      hourEarnings[hour] += (orderData['amount'] ?? 0);
    }

    final data = <Map<String, dynamic>>[];
    final hours = [
      '12AM',
      '1AM',
      '2AM',
      '3AM',
      '4AM',
      '5AM',
      '6AM',
      '7AM',
      '8AM',
      '9AM',
      '10AM',
      '11AM',
      '12PM',
      '1PM',
      '2PM',
      '3PM',
      '4PM',
      '5PM',
      '6PM',
      '7PM',
      '8PM',
      '9PM',
      '10PM',
      '11PM',
    ];

    for (int i = 0; i < 24; i++) {
      data.add({
        'hour': hours[i],
        'requests': hourCounts[i],
        'earnings': hourEarnings[i],
      });
    }

    return data;
  }

  static List<Map<String, dynamic>> _calculateTopLocations(
    List<QueryDocumentSnapshot> orders,
  ) {
    final locationMap = <String, Map<String, dynamic>>{};

    for (final order in orders) {
      final data = order.data() as Map<String, dynamic>?;
      if (data == null) continue;

      final pickupLocation = data['pickupLocation'] ?? 'Unknown';
      final amount = data['amount'] ?? 0;

      if (locationMap.containsKey(pickupLocation)) {
        locationMap[pickupLocation]!['trips'] =
            (locationMap[pickupLocation]!['trips'] as int) + 1;
        locationMap[pickupLocation]!['earnings'] =
            (locationMap[pickupLocation]!['earnings'] as double) + amount;
      } else {
        locationMap[pickupLocation] = {
          'location': pickupLocation,
          'trips': 1,
          'earnings': amount,
        };
      }
    }

    final locations = locationMap.values.toList();
    locations.sort(
      (a, b) => (b['earnings'] as double).compareTo(a['earnings'] as double),
    );

    return locations.take(5).toList();
  }

  static List<Map<String, dynamic>> _calculateWeeklyData(
    List<QueryDocumentSnapshot> orders,
    DateTime now,
  ) {
    final data = <Map<String, dynamic>>[];
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    for (int i = 0; i < 7; i++) {
      final weekStart = now.subtract(Duration(days: now.weekday - 1 + i));
      final dayStart = DateTime(weekStart.year, weekStart.month, weekStart.day);
      final dayEnd = dayStart.add(const Duration(days: 1));

      final dayOrders =
          orders.where((order) {
            final orderData = order.data() as Map<String, dynamic>?;
            final createdAt = orderData?['createdAt'] as Timestamp?;
            if (createdAt == null) return false;
            final orderDate = createdAt.toDate();
            return orderDate.isAfter(dayStart) && orderDate.isBefore(dayEnd);
          }).toList();

      final earnings = dayOrders.fold<double>(0, (sum, order) {
        final orderData = order.data() as Map<String, dynamic>?;
        return sum + (orderData?['amount'] ?? 0);
      });
      final trips = dayOrders.length;

      data.add({'day': days[i], 'earnings': earnings, 'trips': trips});
    }

    return data;
  }

  static Map<String, dynamic> _getSampleAnalyticsData() {
    final now = DateTime.now();
    final random = Random();

    // Generate sample earnings data
    final earningsData = <Map<String, dynamic>>[];
    for (int i = 29; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final earnings = 5000 + random.nextInt(3000);
      earningsData.add({
        'date': date,
        'earnings': earnings.toDouble(),
        'trips': 2 + random.nextInt(5),
      });
    }

    // Generate sample peak hours data
    final peakHoursData = <Map<String, dynamic>>[];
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
      final requests = 5 + (i * 2) + random.nextInt(10);
      peakHoursData.add({
        'hour': hours[i],
        'requests': requests,
        'earnings': requests * 1500.0,
      });
    }

    // Generate sample top locations
    final topLocations = [
      {'location': 'Lagos Airport', 'trips': 45, 'earnings': 67500.0},
      {'location': 'Victoria Island', 'trips': 32, 'earnings': 48000.0},
      {'location': 'Ikeja', 'trips': 28, 'earnings': 42000.0},
      {'location': 'Lekki', 'trips': 25, 'earnings': 37500.0},
      {'location': 'Surulere', 'trips': 20, 'earnings': 30000.0},
    ];

    // Generate sample weekly data
    final weeklyData = <Map<String, dynamic>>[];
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    for (int i = 0; i < days.length; i++) {
      final earnings = 8000 + (i * 1000) + random.nextInt(2000);
      final trips = 3 + (i % 3) + random.nextInt(4);
      weeklyData.add({
        'day': days[i],
        'earnings': earnings.toDouble(),
        'trips': trips,
      });
    }

    return {
      'earningsData': earningsData,
      'peakHoursData': peakHoursData,
      'topLocations': topLocations,
      'weeklyData': weeklyData,
      'totalEarnings': 150000.0,
      'totalTrips': 85,
      'activeOrders': 3,
    };
  }

  /// Get real-time analytics updates
  static Stream<Map<String, dynamic>> getAnalyticsStream() {
    return Stream.periodic(const Duration(minutes: 5), (_) async {
      return await getPartnerAnalytics();
    }).asyncMap((future) => future);
  }
}
