import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:overlay_support/overlay_support.dart';
import 'package:elites_chauffeur_partner/theme/app_theme.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    // Initialization code if needed

    _initialized = true;
  }

  // Send notification to a specific user
  static Future<void> sendNotification(
    String userId,
    String title,
    String message,
    String type, {
    String? orderId,
    String? conversationId,
    Map<String, dynamic>? additionalData,
  }) async {
    try {
      // Store notification in Firestore
      await FirebaseFirestore.instance.collection('notifications').add({
        'userId': userId,
        'title': title,
        'message': message,
        'type': type,
        'orderId': orderId,
        'conversationId': conversationId,
        'additionalData': additionalData,
        'createdAt': FieldValue.serverTimestamp(),
        'isRead': false,
      });

      // Send push notification if user is online
      await _sendPushNotification(userId, title, message, type, additionalData);
    } catch (e) {
      print('Error sending notification: $e');
    }
  }

  // Send push notification via Firebase Cloud Messaging
  static Future<void> _sendPushNotification(
    String userId,
    String title,
    String message,
    String type,
    Map<String, dynamic>? additionalData,
  ) async {
    try {
      // Get user's FCM token
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      final fcmToken = userDoc.data()?['fcmToken'];
      if (fcmToken == null) return;

      // Send via Cloud Functions (you'll need to implement this)
      await FirebaseFirestore.instance.collection('pushNotifications').add({
        'token': fcmToken,
        'title': title,
        'message': message,
        'type': type,
        'data': additionalData,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error sending push notification: $e');
    }
  }

  // Show in-app banner notification
  static void showBannerNotification({
    required String title,
    required String message,
    Duration duration = const Duration(seconds: 4),
  }) {
    showSimpleNotification(
      Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(message),
      background: AppTheme.accentColor,
      duration: duration,
    );
  }

  // Get notifications for a user
  static Stream<QuerySnapshot> getUserNotifications(String userId) {
    return FirebaseFirestore.instance
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots();
  }

  // Mark notification as read
  static Future<void> markAsRead(String notificationId) async {
    await FirebaseFirestore.instance
        .collection('notifications')
        .doc(notificationId)
        .update({'isRead': true});
  }

  // Mark all notifications as read for a user
  static Future<void> markAllAsRead(String userId) async {
    final batch = FirebaseFirestore.instance.batch();
    
    final notifications = await FirebaseFirestore.instance
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .get();

    for (final doc in notifications.docs) {
      batch.update(doc.reference, {'isRead': true});
    }

    await batch.commit();
  }

  // Get unread notification count
  static Stream<int> getUnreadCount(String userId) {
    return FirebaseFirestore.instance
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  // Delete notification
  static Future<void> deleteNotification(String notificationId) async {
    await FirebaseFirestore.instance
        .collection('notifications')
        .doc(notificationId)
        .delete();
  }

  // Delete all notifications for a user
  static Future<void> deleteAllNotifications(String userId) async {
    final batch = FirebaseFirestore.instance.batch();
    
    final notifications = await FirebaseFirestore.instance
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .get();

    for (final doc in notifications.docs) {
      batch.delete(doc.reference);
    }

    await batch.commit();
  }

  // Send booking-specific notifications
  static Future<void> sendBookingNotification({
    required String userId,
    required String title,
    required String message,
    required String orderId,
    String type = 'booking_update',
  }) async {
    await sendNotification(
      userId,
      title,
      message,
      type,
      orderId: orderId,
      additionalData: {
        'orderId': orderId,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  // Send payment notification
  static Future<void> sendPaymentNotification({
    required String userId,
    required String orderId,
    required double amount,
  }) async {
    await sendNotification(
      userId,
      'Payment Received',
      'Payment of ₦${amount.toStringAsFixed(0)} has been received for your booking.',
      'payment_received',
      orderId: orderId,
      additionalData: {
        'amount': amount,
        'orderId': orderId,
      },
    );
  }

  // Send ride status notification
  static Future<void> sendRideStatusNotification({
    required String userId,
    required String orderId,
    required String status,
    String? message,
  }) async {
    String title;
    String defaultMessage;

    switch (status) {
      case 'started':
        title = 'Ride Started';
        defaultMessage = 'Your ride has started. Enjoy your journey!';
        break;
      case 'ended':
        title = 'Ride Ended';
        defaultMessage = 'Your ride has ended. Please leave a review.';
        break;
      case 'cancelled':
        title = 'Ride Cancelled';
        defaultMessage = 'Your ride has been cancelled.';
        break;
      default:
        title = 'Ride Update';
        defaultMessage = 'Your ride status has been updated.';
    }

    await sendNotification(
      userId,
      title,
      message ?? defaultMessage,
      'ride_status',
      orderId: orderId,
      additionalData: {
        'status': status,
        'orderId': orderId,
      },
    );
  }
}