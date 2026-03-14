// ignore_for_file: avoid_types_as_parameter_names

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/order.dart' as app_models;

class OrderService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  // Create a new order
  static Future<String> createOrder({
    required String carId,
    required Map<String, dynamic> carData,
    required String customerName,
    required String customerPhone,
    required String customerEmail,
    required DateTime startDate,
    required DateTime endDate,
    required app_models.OrderType orderType,
    required double totalAmount,
    double? securityPrice,
    double? bodyguardPrice,
    String? pickupLocation,
    String? dropoffLocation,
    String? specialInstructions,
  }) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('User not authenticated');
      }

      // Get car details to get hostId
      final carDoc = await _firestore.collection('cars').doc(carId).get();
      if (!carDoc.exists) {
        throw Exception('Car not found');
      }

      final carDataFromDb = carDoc.data() as Map<String, dynamic>;
      final hostId = carDataFromDb['hostId'];

      // Create order data
      final orderData = {
        'customerId': currentUser.uid,
        'hostId': hostId,
        'carId': carId,
        'carData': carData,
        'customerName': customerName,
        'customerPhone': customerPhone,
        'customerEmail': customerEmail,
        'startDate': Timestamp.fromDate(startDate),
        'endDate': Timestamp.fromDate(endDate),
        'orderType': orderType.toString().split('.').last,
        'status': app_models.OrderStatus.pending.toString().split('.').last,
        'totalAmount': totalAmount,
        'securityPrice': securityPrice,
        'bodyguardPrice': bodyguardPrice,
        'pickupLocation': pickupLocation,
        'dropoffLocation': dropoffLocation,
        'specialInstructions': specialInstructions,
        'createdAt': FieldValue.serverTimestamp(),
        'isPaid': false,
      };

      // Add order to Firestore
      final orderRef = await _firestore.collection('orders').add(orderData);
      
      return orderRef.id;
    } catch (e) {
      throw Exception('Failed to create order: $e');
    }
  }

  // Get orders for a partner
  static Stream<List<app_models.Order>> getPartnerOrders(app_models.OrderStatus? status) {
    final partnerId = _auth.currentUser?.uid;
    if (partnerId == null) return Stream.value([]);

    Query query = _firestore
        .collection('orders')
        .where('hostId', isEqualTo: partnerId)
        .orderBy('createdAt', descending: true);

    if (status != null) {
      query = query.where('status', isEqualTo: status.toString().split('.').last);
    }

    return query.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => app_models.Order.fromFirestore(doc)).toList();
    });
  }

  // Get orders for a customer
  static Stream<List<app_models.Order>> getCustomerOrders(app_models.OrderStatus? status) {
    final customerId = _auth.currentUser?.uid;
    if (customerId == null) return Stream.value([]);

    Query query = _firestore
        .collection('orders')
        .where('customerId', isEqualTo: customerId)
        .orderBy('createdAt', descending: true);

    if (status != null) {
      query = query.where('status', isEqualTo: status.toString().split('.').last);
    }

    return query.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => app_models.Order.fromFirestore(doc)).toList();
    });
  }

  // Get a specific order
  static Future<app_models.Order?> getOrder(String orderId) async {
    try {
      final doc = await _firestore.collection('orders').doc(orderId).get();
      if (doc.exists) {
        return app_models.Order.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get order: $e');
    }
  }

  // Update order status (for partners)
  static Future<void> updateOrderStatus(
    String orderId, 
    app_models.OrderStatus newStatus, 
    String action, {
    String? rejectionReason,
  }) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('User not authenticated');
      }

      // Verify the user is the host of this order
      final order = await getOrder(orderId);
      if (order == null) {
        throw Exception('Order not found');
      }

      if (order.hostId != currentUser.uid) {
        throw Exception('Unauthorized to update this order');
      }

      final updateData = {
        'status': newStatus.toString().split('.').last,
        'updatedAt': FieldValue.serverTimestamp(),
        'lastAction': action,
        'lastActionBy': currentUser.uid,
        'lastActionAt': FieldValue.serverTimestamp(),
      };

      if (rejectionReason != null) {
        updateData['rejectionReason'] = rejectionReason;
      }

      await _firestore.collection('orders').doc(orderId).update(updateData);
    } catch (e) {
      throw Exception('Failed to update order status: $e');
    }
  }

  // Cancel order (for customers)
  static Future<void> cancelOrder(String orderId) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('User not authenticated');
      }

      // Verify the user is the customer of this order
      final order = await getOrder(orderId);
      if (order == null) {
        throw Exception('Order not found');
      }

      if (order.customerId != currentUser.uid) {
        throw Exception('Unauthorized to cancel this order');
      }

      // Only allow cancellation if order is pending or confirmed
      if (order.status != app_models.OrderStatus.pending && order.status != app_models.OrderStatus.confirmed) {
        throw Exception('Cannot cancel order in current status');
      }

      await _firestore.collection('orders').doc(orderId).update({
        'status': app_models.OrderStatus.cancelled.toString().split('.').last,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to cancel order: $e');
    }
  }

  // Mark order as paid
  static Future<void> markOrderAsPaid(String orderId, String paymentMethod, String transactionId) async {
    try {
      await _firestore.collection('orders').doc(orderId).update({
        'isPaid': true,
        'paymentMethod': paymentMethod,
        'transactionId': transactionId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to mark order as paid: $e');
    }
  }

  // Get order statistics for partner
  static Future<Map<String, dynamic>> getPartnerOrderStats() async {
    try {
      final partnerId = _auth.currentUser?.uid;
      if (partnerId == null) {
        throw Exception('User not authenticated');
      }

      final ordersSnapshot = await _firestore
          .collection('orders')
          .where('hostId', isEqualTo: partnerId)
          .get();

      final orders = ordersSnapshot.docs.map((doc) => app_models.Order.fromFirestore(doc)).toList();

      int totalOrders = orders.length;
      int pendingOrders = orders.where((order) => order.status == app_models.OrderStatus.pending).length;
      int activeOrders = orders.where((order) => order.isActive).length;
      int completedOrders = orders.where((order) => order.isCompleted).length;
      int cancelledOrders = orders.where((order) => order.isCancelled).length;
      double totalEarnings = orders
          .where((order) => order.isCompleted && order.isPaid)
          .fold(0.0, (sum, order) => sum + order.totalAmount);

      return {
        'totalOrders': totalOrders,
        'pendingOrders': pendingOrders,
        'activeOrders': activeOrders,
        'completedOrders': completedOrders,
        'cancelledOrders': cancelledOrders,
        'totalEarnings': totalEarnings,
      };
    } catch (e) {
      throw Exception('Failed to get order statistics: $e');
    }
  }

  // Check if car is available for booking
  static Future<bool> isCarAvailable(String carId, DateTime startDate, DateTime endDate) async {
    try {
      // Check if car exists and is available
      final carDoc = await _firestore.collection('cars').doc(carId).get();
      if (!carDoc.exists) return false;

      final carData = carDoc.data() as Map<String, dynamic>;
      if (carData['isAvailable'] != true) return false;

      // Check for conflicting orders
      final conflictingOrders = await _firestore
          .collection('orders')
          .where('carId', isEqualTo: carId)
          .where('status', whereIn: [
            app_models.OrderStatus.pending.toString().split('.').last,
            app_models.OrderStatus.confirmed.toString().split('.').last,
            app_models.OrderStatus.ongoing.toString().split('.').last,
          ])
          .get();

      for (final doc in conflictingOrders.docs) {
        final order = app_models.Order.fromFirestore(doc);
        
        // Check for date overlap
        if (startDate.isBefore(order.endDate) && endDate.isAfter(order.startDate)) {
          return false; // Conflict found
        }
      }

      return true;
    } catch (e) {
      throw Exception('Failed to check car availability: $e');
    }
  }
} 