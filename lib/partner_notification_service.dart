import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:overlay_support/overlay_support.dart';
import 'theme/app_theme.dart';

class PartnerNotificationService {
  static final PartnerNotificationService _instance = PartnerNotificationService._internal();
  factory PartnerNotificationService() => _instance;
  PartnerNotificationService._internal();

  final Map<String, String> _lastStatuses = {};
  StreamSubscription<QuerySnapshot>? _bookingListener;
  final bool _initialized = false;

  void start(BuildContext context) {
    final partnerId = FirebaseAuth.instance.currentUser?.uid;
    if (partnerId == null) return;

    _bookingListener?.cancel();
    _bookingListener = FirebaseFirestore.instance
        .collection('bookings')
        .where('hostId', isEqualTo: partnerId)
        .snapshots()
        .listen((snapshot) => _onBookingsUpdate(context, snapshot, partnerId));
  }

  void _onBookingsUpdate(BuildContext context, QuerySnapshot snapshot, String partnerId) {
    for (final doc in snapshot.docs) {
      final bookingId = doc.id;
      final data = doc.data() as Map<String, dynamic>;
      final status = data['status'] as String? ?? '';
      final prevStatus = _lastStatuses[bookingId];

      String? type;
      String? title;
      String? message;

      if (prevStatus == null && status == 'pending') {
        type = 'new_request';
        title = 'New Booking Request';
        message = 'You have a new booking request!';
      } else if (prevStatus != null && prevStatus != status) {
        switch (status) {
          case 'confirmed':
            type = 'confirmed';
            title = 'Booking Confirmed';
            message = 'A customer has made payment. Booking is now confirmed!';
            break;
          case 'cancelled':
            type = 'cancelled';
            title = 'Booking Cancelled';
            message = 'A booking was cancelled by the customer.';
            break;
          case 'expired':
            type = 'expired';
            title = 'Booking Expired';
            message = 'A booking request expired due to no response.';
            break;
          case 'rejected':
            type = 'rejected';
            title = 'Booking Rejected';
            message = 'A booking was rejected.';
            break;
        }
      }

      if (type != null && title != null && message != null) {
        // Show in-app banner
        showSimpleNotification(
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text(message),
          background: AppTheme.accentColor,
          duration: const Duration(seconds: 4),
        );

        // Write to Firestore notifications collection
        FirebaseFirestore.instance.collection('notifications').add({
          'userId': partnerId,
          'title': title,
          'message': message,
          'type': type,
          'bookingId': bookingId,
          'createdAt': FieldValue.serverTimestamp(),
          'isRead': false,
        });
      }

      _lastStatuses[bookingId] = status;
    }
  }

  void dispose() {
    _bookingListener?.cancel();
  }
}