import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:overlay_support/overlay_support.dart';
import '../theme/app_theme.dart';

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
      // Remove debugPrint('Error sending notification: $e');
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
      final userDoc =
          await FirebaseFirestore.instance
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
      // Remove debugPrint('Error sending push notification: $e');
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

    final notifications =
        await FirebaseFirestore.instance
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

    final notifications =
        await FirebaseFirestore.instance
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
      additionalData: {'amount': amount, 'orderId': orderId},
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
      additionalData: {'status': status, 'orderId': orderId},
    );
  }

  // Send wallet/payout notifications
  static Future<void> sendPayoutNotification({
    required String userId,
    required double amount,
    required String status,
    String? transactionId,
    String? failureReason,
  }) async {
    String title;
    String message;
    String type;

    switch (status) {
      case 'initiated':
        title = 'Withdrawal Initiated';
        message =
            'Your withdrawal of ₦${amount.toStringAsFixed(0)} has been initiated. You will receive the funds shortly.';
        type = 'payout_initiated';
        break;
      case 'completed':
        title = 'Withdrawal Completed';
        message =
            'Your withdrawal of ₦${amount.toStringAsFixed(0)} has been completed and sent to your bank account.';
        type = 'payout_completed';
        break;
      case 'failed':
        title = 'Withdrawal Failed';
        message =
            'Your withdrawal of ₦${amount.toStringAsFixed(0)} failed. ${failureReason ?? 'Please try again later.'}';
        type = 'payout_failed';
        break;
      case 'scheduled':
        title = 'Scheduled Payout Processed';
        message =
            'Your scheduled payout of ₦${amount.toStringAsFixed(0)} has been processed and sent to your bank account.';
        type = 'scheduled_payout';
        break;
      default:
        title = 'Payout Update';
        message = 'Your payout status has been updated.';
        type = 'payout_update';
    }

    await sendNotification(
      userId,
      title,
      message,
      type,
      additionalData: {
        'amount': amount,
        'status': status,
        'transactionId': transactionId,
        'failureReason': failureReason,
      },
    );
  }

  // Send verification status notifications
  static Future<void> sendVerificationNotification({
    required String userId,
    required String status,
    String? reason,
  }) async {
    String title;
    String message;
    String type;

    switch (status) {
      case 'pending':
        title = 'Verification Submitted';
        message =
            'Your verification request has been submitted and is under review. We will notify you once the review is complete.';
        type = 'verification_pending';
        break;
      case 'approved':
        title = 'Verification Approved! 🎉';
        message =
            'Congratulations! Your verification has been approved. You now have the ElitePro verified badge.';
        type = 'verification_approved';
        break;
      case 'rejected':
        title = 'Verification Rejected';
        message =
            'Your verification was not approved. ${reason ?? 'Please review your submission and try again.'}';
        type = 'verification_rejected';
        break;
      default:
        title = 'Verification Update';
        message = 'Your verification status has been updated.';
        type = 'verification_update';
    }

    await sendNotification(
      userId,
      title,
      message,
      type,
      additionalData: {'status': status, 'reason': reason},
    );
  }

  // Send subscription notifications
  static Future<void> sendSubscriptionNotification({
    required String userId,
    required String status,
    required String planName,
    double? amount,
    String? reason,
  }) async {
    String title;
    String message;
    String type;

    switch (status) {
      case 'activated':
        title = 'ElitePro Subscription Activated! ⭐';
        message =
            'Welcome to ElitePro! Your subscription has been activated. You now have access to premium features and reduced commission rates.';
        type = 'subscription_activated';
        break;
      case 'cancelled':
        title = 'Subscription Cancelled';
        message =
            'Your ElitePro subscription has been cancelled. You will continue to have access until the end of your current billing period.';
        type = 'subscription_cancelled';
        break;
      case 'payment_failed':
        title = 'Payment Failed';
        message =
            'Your ElitePro subscription payment failed. Please update your payment method to continue enjoying ElitePro benefits.';
        type = 'subscription_payment_failed';
        break;
      case 'expiring_soon':
        title = 'Subscription Expiring Soon';
        message =
            'Your ElitePro subscription will expire in 3 days. Renew now to continue enjoying premium benefits.';
        type = 'subscription_expiring';
        break;
      case 'expired':
        title = 'Subscription Expired';
        message =
            'Your ElitePro subscription has expired. You have been moved to Standard Partner status.';
        type = 'subscription_expired';
        break;
      default:
        title = 'Subscription Update';
        message = 'Your subscription status has been updated.';
        type = 'subscription_update';
    }

    await sendNotification(
      userId,
      title,
      message,
      type,
      additionalData: {
        'status': status,
        'planName': planName,
        'amount': amount,
        'reason': reason,
      },
    );
  }

  // Send promotion payment notification
  static Future<void> sendPromotionNotification({
    required String userId,
    required String status,
    required String carId,
    required String planId,
    required double amount,
    String? reference,
    String? failureReason,
  }) async {
    String title;
    String message;
    String type;

    switch (status) {
      case 'activated':
        title = 'Promotion Activated! 🎉';
        message =
            'Your car promotion has been successfully activated for ₦${amount.toStringAsFixed(2)}. Your car will now appear at the top of search results.';
        type = 'promotion_activated';
        break;
      case 'payment_failed':
        title = 'Promotion Payment Failed';
        message =
            'Your promotion payment of ₦${amount.toStringAsFixed(2)} failed. ${failureReason ?? 'Please try again.'}';
        type = 'promotion_payment_failed';
        break;
      case 'expired':
        title = 'Promotion Expired';
        message =
            'Your car promotion has expired. Renew now to continue getting top visibility.';
        type = 'promotion_expired';
        break;
      default:
        title = 'Promotion Update';
        message = 'Your promotion status has been updated.';
        type = 'promotion_update';
    }

    await sendNotification(
      userId,
      title,
      message,
      type,
      additionalData: {
        'status': status,
        'carId': carId,
        'planId': planId,
        'amount': amount,
        'reference': reference,
        'failureReason': failureReason,
      },
    );
  }

  // Send bank account verification notification
  static Future<void> sendBankAccountNotification({
    required String userId,
    required String status,
    String? bankName,
    String? accountNumber,
  }) async {
    String title;
    String message;
    String type;

    switch (status) {
      case 'verified':
        title = 'Bank Account Verified';
        message =
            'Your ${bankName ?? 'bank'} account ending in ${accountNumber?.substring(accountNumber.length - 4) ?? '****'} has been verified successfully.';
        type = 'bank_account_verified';
        break;
      case 'verification_failed':
        title = 'Bank Account Verification Failed';
        message =
            'We could not verify your bank account. Please check your account details and try again.';
        type = 'bank_account_verification_failed';
        break;
      default:
        title = 'Bank Account Update';
        message = 'Your bank account status has been updated.';
        type = 'bank_account_update';
    }

    await sendNotification(
      userId,
      title,
      message,
      type,
      additionalData: {
        'status': status,
        'bankName': bankName,
        'accountNumber': accountNumber,
      },
    );
  }
}
