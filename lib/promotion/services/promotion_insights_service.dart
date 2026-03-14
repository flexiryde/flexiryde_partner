// Firestore Schema Proposal:
//
// Collection: promotions
//   Document: <promotionId>
//     Fields:
//       carId: string
//       partnerId: string
//       planId: string
//       startDate: Timestamp
//       endDate: Timestamp
//       isActive: bool
//       paymentRef: string
//
// Subcollection: analytics
//   Document: <date> (e.g., 2024-07-09)
//     Fields:
//       views: int
//       clicks: int
//       viewTime: int (seconds)
//       trafficSources: Map<String, int> (state -> views)
//
// Example path: promotions/<promotionId>/analytics/2024-07-09

import 'package:cloud_firestore/cloud_firestore.dart';

class PromotionInsightsService {
  static final PromotionInsightsService instance = PromotionInsightsService._();
  PromotionInsightsService._();

  // Fetch promotion insights for a car
  Future<Map<String, dynamic>> fetchInsights(String carId) async {
    // Find the active promotion for this car
    final promoSnap =
        await FirebaseFirestore.instance
            .collection('promotions')
            .where('carId', isEqualTo: carId)
            .where('isActive', isEqualTo: true)
            .limit(1)
            .get();
    if (promoSnap.docs.isEmpty) {
      return {'hasData': false};
    }
    final promoId = promoSnap.docs.first.id;
    // Fetch analytics subcollection (last 30 days)
    final now = DateTime.now();
    final fromDate = now.subtract(const Duration(days: 30));
    final analyticsSnap =
        await FirebaseFirestore.instance
            .collection('promotions')
            .doc(promoId)
            .collection('analytics')
            .where(
              FieldPath.documentId,
              isGreaterThanOrEqualTo: _dateString(fromDate),
            )
            .get();
    if (analyticsSnap.docs.isEmpty) {
      return {'hasData': false};
    }
    // Aggregate metrics
    int totalViews = 0;
    int totalClicks = 0;
    int totalViewTime = 0;
    Map<String, int> trafficSources = {};
    List<Map<String, dynamic>> daily = [];
    for (var doc in analyticsSnap.docs) {
      final data = doc.data();
      totalViews += _toInt(data['views']);
      totalClicks += _toInt(data['clicks']);
      totalViewTime += _toInt(data['viewTime']);
      if (data['trafficSources'] != null) {
        (data['trafficSources'] as Map<String, dynamic>).forEach((k, v) {
          trafficSources[k] = (trafficSources[k] ?? 0) + _toInt(v);
        });
      }
      daily.add({
        'date': doc.id,
        'views': _toInt(data['views']),
        'clicks': _toInt(data['clicks']),
        'viewTime': _toInt(data['viewTime']),
      });
    }
    return {
      'hasData': true,
      'totalViews': totalViews,
      'totalClicks': totalClicks,
      'totalViewTime': totalViewTime,
      'trafficSources': trafficSources,
      'daily': daily,
    };
  }

  // Fetch traffic sources for a car (not needed, included in fetchInsights)
  Future<List<Map<String, dynamic>>> fetchTrafficSources(String carId) async {
    // Deprecated: use fetchInsights
    return [];
  }

  // Usage:
  //   await PromotionInsightsService.incrementView(carId, state: 'Lagos');
  //   await PromotionInsightsService.incrementClick(carId);
  static Future<void> incrementView(String carId, {String? state}) async {
    final promoSnap =
        await FirebaseFirestore.instance
            .collection('promotions')
            .where('carId', isEqualTo: carId)
            .where('isActive', isEqualTo: true)
            .limit(1)
            .get();
    if (promoSnap.docs.isEmpty) return;
    final promoId = promoSnap.docs.first.id;
    final today = _dateString(DateTime.now());
    final analyticsRef = FirebaseFirestore.instance
        .collection('promotions')
        .doc(promoId)
        .collection('analytics')
        .doc(today);
    final updates = {
      'views': FieldValue.increment(1),
      if (state != null) 'trafficSources.$state': FieldValue.increment(1),
    };
    await analyticsRef.set(updates, SetOptions(merge: true));
  }

  static Future<void> incrementClick(String carId) async {
    final promoSnap =
        await FirebaseFirestore.instance
            .collection('promotions')
            .where('carId', isEqualTo: carId)
            .where('isActive', isEqualTo: true)
            .limit(1)
            .get();
    if (promoSnap.docs.isEmpty) return;
    final promoId = promoSnap.docs.first.id;
    final today = _dateString(DateTime.now());
    final analyticsRef = FirebaseFirestore.instance
        .collection('promotions')
        .doc(promoId)
        .collection('analytics')
        .doc(today);
    await analyticsRef.set({
      'clicks': FieldValue.increment(1),
    }, SetOptions(merge: true));
  }

  static String _dateString(DateTime dt) {
    return '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  static int _toInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}
