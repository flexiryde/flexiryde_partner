// ignore_for_file: unused_field, avoid_print, duplicate_ignore, avoid_types_as_parameter_names

import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'subscription_service.dart';

class DispatchService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  // Priority weights for different factors
  static const double _eliteProWeight = 0.4; // 40% weight for ElitePro status
  static const double _distanceWeight = 0.25; // 25% weight for distance
  static const double _ratingWeight = 0.15; // 15% weight for partner rating
  static const double _availabilityWeight = 0.1; // 10% weight for availability
  static const double _rideValueWeight = 0.1; // 10% weight for ride value

  /// Get available partners for a ride request
  static Future<List<Map<String, dynamic>>> getAvailablePartners({
    required double pickupLat,
    required double pickupLng,
    required double dropoffLat,
    required double dropoffLng,
    required double rideValue,
    required String rideType,
    int limit = 10,
  }) async {
    try {
      // Get all active partners within a reasonable radius
      final nearbyPartners = await _getNearbyPartners(
        pickupLat: pickupLat,
        pickupLng: pickupLng,
        radiusKm: 20.0, // 20km radius
      );

      if (nearbyPartners.isEmpty) {
        return [];
      }

      // Calculate priority scores for each partner
      final scoredPartners = await _calculatePriorityScores(
        partners: nearbyPartners,
        pickupLat: pickupLat,
        pickupLng: pickupLng,
        dropoffLat: dropoffLat,
        dropoffLng: dropoffLng,
        rideValue: rideValue,
        rideType: rideType,
      );

      // Sort by priority score (highest first)
      scoredPartners.sort((a, b) => (b['priorityScore'] as double).compareTo(a['priorityScore'] as double));

      // Return top partners
      return scoredPartners.take(limit).toList();
    } catch (e) {
      // ignore: avoid_print
      print('Error getting available partners: $e');
      return [];
    }
  }

  /// Get nearby partners based on location
  static Future<List<Map<String, dynamic>>> _getNearbyPartners({
    required double pickupLat,
    required double pickupLng,
    required double radiusKm,
  }) async {
    try {
      // Get all active partners
      final partnersQuery = await _firestore
          .collection('partners')
          .where('status', isEqualTo: 'active')
          .where('isOnline', isEqualTo: true)
          .get();

      final partners = <Map<String, dynamic>>[];

      for (final doc in partnersQuery.docs) {
        final partnerData = doc.data();
        final partnerLat = partnerData['currentLocation']?['latitude'] ?? 0.0;
        final partnerLng = partnerData['currentLocation']?['longitude'] ?? 0.0;

        // Calculate distance from pickup location (simplified)
        final distance = _calculateDistance(
          pickupLat, pickupLng, partnerLat, partnerLng
        );

        // Only include partners within the radius
        if (distance <= radiusKm) {
          partners.add({
            ...partnerData,
            'partnerId': doc.id,
            'distanceToPickup': distance,
          });
        }
      }

      return partners;
    } catch (e) {
      print('Error getting nearby partners: $e');
      return [];
    }
  }

  /// Calculate distance between two points (simplified)
  static double _calculateDistance(double lat1, double lng1, double lat2, double lng2) {
    const double earthRadius = 6371; // Earth's radius in kilometers
    
    final dLat = _degreesToRadians(lat2 - lat1);
    final dLng = _degreesToRadians(lng2 - lng1);
    
    final a = sin(dLat / 2) * sin(dLat / 2) +
              cos(_degreesToRadians(lat1)) * cos(_degreesToRadians(lat2)) *
              sin(dLng / 2) * sin(dLng / 2);
    
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    
    return earthRadius * c;
  }

  static double _degreesToRadians(double degrees) {
    return degrees * (pi / 180);
  }

  /// Calculate priority scores for partners
  static Future<List<Map<String, dynamic>>> _calculatePriorityScores({
    required List<Map<String, dynamic>> partners,
    required double pickupLat,
    required double pickupLng,
    required double dropoffLat,
    required double dropoffLng,
    required double rideValue,
    required String rideType,
  }) async {
    final scoredPartners = <Map<String, dynamic>>[];

    for (final partner in partners) {
      final partnerId = partner['partnerId'] as String;
      
      // Get partner subscription status
      final hasElitePro = await SubscriptionService.hasEliteProBenefits();
      
      // Get partner rating and stats
      final partnerStats = await _getPartnerStats(partnerId);
      
      // Calculate individual scores
      final eliteProScore = hasElitePro ? 1.0 : 0.0;
      final distanceScore = _calculateDistanceScore(partner['distanceToPickup'] as double);
      final ratingScore = _calculateRatingScore(partnerStats['rating'] ?? 0.0);
      final availabilityScore = _calculateAvailabilityScore(partnerStats);
      final rideValueScore = _calculateRideValueScore(rideValue, rideType, hasElitePro);

      // Calculate weighted priority score
      final priorityScore = (eliteProScore * _eliteProWeight) +
                           (distanceScore * _distanceWeight) +
                           (ratingScore * _ratingWeight) +
                           (availabilityScore * _availabilityWeight) +
                           (rideValueScore * _rideValueWeight);

      scoredPartners.add({
        ...partner,
        'priorityScore': priorityScore,
        'eliteProScore': eliteProScore,
        'distanceScore': distanceScore,
        'ratingScore': ratingScore,
        'availabilityScore': availabilityScore,
        'rideValueScore': rideValueScore,
        'hasElitePro': hasElitePro,
        'partnerStats': partnerStats,
      });
    }

    return scoredPartners;
  }

  /// Get partner statistics
  static Future<Map<String, dynamic>> _getPartnerStats(String partnerId) async {
    try {
      // Get partner's recent orders
      final ordersQuery = await _firestore
          .collection('orders')
          .where('partnerId', isEqualTo: partnerId)
          .where('status', whereIn: ['completed', 'cancelled'])
          .orderBy('createdAt', descending: true)
          .limit(100)
          .get();

      final orders = ordersQuery.docs;
      
      if (orders.isEmpty) {
        return {
          'rating': 0.0,
          'completedOrders': 0,
          'cancelledOrders': 0,
          'totalEarnings': 0.0,
          'averageResponseTime': 0.0,
          'acceptanceRate': 0.0,
        };
      }

      // Calculate statistics
      final completedOrders = orders.where((doc) => doc.data()['status'] == 'completed').length;
      final cancelledOrders = orders.where((doc) => doc.data()['status'] == 'cancelled').length;
      final totalOrders = orders.length;
      
      final totalEarnings = orders
          .where((doc) => doc.data()['status'] == 'completed')
          .fold<double>(0, (sum, doc) => sum + (doc.data()['amount'] ?? 0));

      final averageRating = orders
          .where((doc) => doc.data()['rating'] != null)
          .fold<double>(0, (sum, doc) => sum + (doc.data()['rating'] ?? 0));
      
      final ratingCount = orders.where((doc) => doc.data()['rating'] != null).length;
      final averageRatingValue = ratingCount > 0 ? averageRating / ratingCount : 0.0;

      // Calculate average response time (time from request to acceptance)
      final responseTimes = <int>[];
      for (final order in orders) {
        final data = order.data();
        final requestTime = (data['createdAt'] as Timestamp).millisecondsSinceEpoch;
        final acceptTime = data['acceptedAt'] != null 
            ? (data['acceptedAt'] as Timestamp).millisecondsSinceEpoch 
            : null;
        
        if (acceptTime != null) {
          responseTimes.add(acceptTime - requestTime);
        }
      }
      
      final averageResponseTime = responseTimes.isNotEmpty 
          ? responseTimes.reduce((a, b) => a + b) / responseTimes.length 
          : 0.0;

      return {
        'rating': averageRatingValue,
        'completedOrders': completedOrders,
        'cancelledOrders': cancelledOrders,
        'totalEarnings': totalEarnings,
        'averageResponseTime': averageResponseTime,
        'acceptanceRate': totalOrders > 0 ? completedOrders / totalOrders : 0.0,
      };
    } catch (e) {
      print('Error getting partner stats: $e');
      return {
        'rating': 0.0,
        'completedOrders': 0,
        'cancelledOrders': 0,
        'totalEarnings': 0.0,
        'averageResponseTime': 0.0,
        'acceptanceRate': 0.0,
      };
    }
  }

  /// Calculate distance score (closer is better)
  static double _calculateDistanceScore(double distanceKm) {
    // Exponential decay: closer partners get higher scores
    return exp(-distanceKm / 5.0); // 5km is the reference distance
  }

  /// Calculate rating score
  static double _calculateRatingScore(double rating) {
    // Normalize rating to 0-1 scale (assuming 5-star system)
    return (rating / 5.0).clamp(0.0, 1.0);
  }

  /// Calculate availability score
  static double _calculateAvailabilityScore(Map<String, dynamic> stats) {
    final acceptanceRate = stats['acceptanceRate'] ?? 0.0;
    final averageResponseTime = stats['averageResponseTime'] ?? 0.0;
    
    // Higher acceptance rate = better score
    final acceptanceScore = acceptanceRate;
    
    // Lower response time = better score (normalize to 0-1)
    final maxResponseTime = 60000; // 1 minute in milliseconds
    final responseScore = 1.0 - (averageResponseTime / maxResponseTime).clamp(0.0, 1.0);
    
    // Weighted average
    return (acceptanceScore * 0.7) + (responseScore * 0.3);
  }

  /// Calculate ride value score
  static double _calculateRideValueScore(double rideValue, String rideType, bool hasElitePro) {
    // Base score based on ride value
    double baseScore = 0.0;
    
    if (rideValue >= 50000) {
      baseScore = 1.0; // Premium rides
    } else if (rideValue >= 25000) {
      baseScore = 0.8; // High-value rides
    } else if (rideValue >= 10000) {
      baseScore = 0.6; // Medium-value rides
    } else {
      baseScore = 0.4; // Standard rides
    }

    // ElitePro partners get bonus for high-value rides
    if (hasElitePro && rideValue >= 25000) {
      baseScore *= 1.2; // 20% bonus for ElitePro on high-value rides
    }

    // Bonus for specific ride types
    switch (rideType.toLowerCase()) {
      case 'luxury':
        baseScore *= 1.1;
        break;
      case 'airport':
        baseScore *= 1.05;
        break;
      case 'corporate':
        baseScore *= 1.08;
        break;
    }

    return baseScore.clamp(0.0, 1.0);
  }

  /// Assign ride to the best available partner
  static Future<Map<String, dynamic>?> assignRideToPartner({
    required String rideId,
    required List<Map<String, dynamic>> availablePartners,
  }) async {
    try {
      if (availablePartners.isEmpty) {
        return null;
      }

      // Get the highest priority partner
      final selectedPartner = availablePartners.first;
      final partnerId = selectedPartner['partnerId'] as String;

      // Update ride with assigned partner
      await _firestore.collection('rides').doc(rideId).update({
        'assignedPartnerId': partnerId,
        'assignedAt': FieldValue.serverTimestamp(),
        'status': 'assigned',
        'priorityScore': selectedPartner['priorityScore'],
        'assignmentFactors': {
          'eliteProScore': selectedPartner['eliteProScore'],
          'distanceScore': selectedPartner['distanceScore'],
          'ratingScore': selectedPartner['ratingScore'],
          'availabilityScore': selectedPartner['availabilityScore'],
          'rideValueScore': selectedPartner['rideValueScore'],
          'hasElitePro': selectedPartner['hasElitePro'],
        },
      });

      // Send notification to partner
      await _sendRideNotification(partnerId, rideId);

      return selectedPartner;
    } catch (e) {
      print('Error assigning ride to partner: $e');
      return null;
    }
  }

  /// Send ride notification to partner
  static Future<void> _sendRideNotification(String partnerId, String rideId) async {
    try {
      // Create notification for partner
      await _firestore.collection('notifications').add({
        'partnerId': partnerId,
        'rideId': rideId,
        'type': 'new_ride_assignment',
        'title': 'New Ride Assignment',
        'message': 'You have been assigned a new ride. Tap to view details.',
        'createdAt': FieldValue.serverTimestamp(),
        'isRead': false,
        'priority': 'high',
      });

      // Update partner's current ride
      await _firestore.collection('partners').doc(partnerId).update({
        'currentRideId': rideId,
        'lastNotificationAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error sending ride notification: $e');
    }
  }

  /// Get ride priority information
  static Future<Map<String, dynamic>> getRidePriorityInfo({
    required double rideValue,
    required String rideType,
    required double pickupLat,
    required double pickupLng,
  }) async {
    try {
      // Get available partners for this ride
      final availablePartners = await getAvailablePartners(
        pickupLat: pickupLat,
        pickupLng: pickupLng,
        dropoffLat: pickupLat, // Placeholder
        dropoffLng: pickupLng, // Placeholder
        rideValue: rideValue,
        rideType: rideType,
        limit: 5,
      );

      if (availablePartners.isEmpty) {
        return {
          'hasEliteProPartners': false,
          'estimatedWaitTime': 'No partners available',
          'priorityLevel': 'low',
          'eliteProAdvantage': false,
        };
      }

      // Check if any ElitePro partners are available
      final eliteProPartners = availablePartners.where((p) => p['hasElitePro'] == true).toList();
      final hasEliteProPartners = eliteProPartners.isNotEmpty;

      // Calculate estimated wait time
      String estimatedWaitTime;
      if (hasEliteProPartners) {
        estimatedWaitTime = '2-5 minutes (ElitePro priority)';
      } else {
        estimatedWaitTime = '5-10 minutes';
      }

      // Determine priority level
      String priorityLevel;
      if (rideValue >= 50000) {
        priorityLevel = 'premium';
      } else if (rideValue >= 25000) {
        priorityLevel = 'high';
      } else {
        priorityLevel = 'standard';
      }

      return {
        'hasEliteProPartners': hasEliteProPartners,
        'estimatedWaitTime': estimatedWaitTime,
        'priorityLevel': priorityLevel,
        'eliteProAdvantage': hasEliteProPartners && rideValue >= 25000,
        'availablePartners': availablePartners.length,
        'eliteProPartners': eliteProPartners.length,
      };
    } catch (e) {
      print('Error getting ride priority info: $e');
      return {
        'hasEliteProPartners': false,
        'estimatedWaitTime': 'Unable to calculate',
        'priorityLevel': 'unknown',
        'eliteProAdvantage': false,
      };
    }
  }

  /// Update partner location for dispatch calculations
  static Future<void> updatePartnerLocation({
    required String partnerId,
    required double latitude,
    required double longitude,
  }) async {
    try {
      await _firestore.collection('partners').doc(partnerId).update({
        'currentLocation': {
          'latitude': latitude,
          'longitude': longitude,
          'updatedAt': FieldValue.serverTimestamp(),
        },
      });
    } catch (e) {
      print('Error updating partner location: $e');
    }
  }

  /// Get dispatch statistics for analytics
  static Future<Map<String, dynamic>> getDispatchStats() async {
    try {
      final now = DateTime.now();
      final last24Hours = now.subtract(const Duration(hours: 24));

      // Get rides from last 24 hours
      final ridesQuery = await _firestore
          .collection('rides')
          .where('createdAt', isGreaterThanOrEqualTo: last24Hours)
          .get();

      final rides = ridesQuery.docs;
      
      int totalRides = rides.length;
      int eliteProRides = 0;
      int highValueRides = 0;
      int eliteProHighValueRides = 0;
      double totalValue = 0.0;

      for (final ride in rides) {
        final data = ride.data();
        final value = data['value'] ?? 0.0;
        final assignedPartnerId = data['assignedPartnerId'];
        final assignmentFactors = data['assignmentFactors'];

        totalValue += value;

        if (value >= 25000) {
          highValueRides++;
        }

        if (assignedPartnerId != null && assignmentFactors != null) {
          final hasElitePro = assignmentFactors['hasElitePro'] ?? false;
          if (hasElitePro) {
            eliteProRides++;
            if (value >= 25000) {
              eliteProHighValueRides++;
            }
          }
        }
      }

      return {
        'totalRides': totalRides,
        'eliteProRides': eliteProRides,
        'highValueRides': highValueRides,
        'eliteProHighValueRides': eliteProHighValueRides,
        'totalValue': totalValue,
        'eliteProRidePercentage': totalRides > 0 ? (eliteProRides / totalRides) * 100 : 0.0,
        'highValueRidePercentage': totalRides > 0 ? (highValueRides / totalRides) * 100 : 0.0,
        'eliteProHighValuePercentage': highValueRides > 0 ? (eliteProHighValueRides / highValueRides) * 100 : 0.0,
      };
    } catch (e) {
      print('Error getting dispatch stats: $e');
      return {
        'totalRides': 0,
        'eliteProRides': 0,
        'highValueRides': 0,
        'eliteProHighValueRides': 0,
        'totalValue': 0.0,
        'eliteProRidePercentage': 0.0,
        'highValueRidePercentage': 0.0,
        'eliteProHighValuePercentage': 0.0,
      };
    }
  }
} 