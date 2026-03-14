import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:overlay_support/overlay_support.dart';
import 'theme/app_theme.dart';

class PartnerNotificationService {
  static final PartnerNotificationService _instance =
      PartnerNotificationService._internal();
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

  void _onBookingsUpdate(
    BuildContext context,
    QuerySnapshot snapshot,
    String partnerId,
  ) {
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
          case 'ongoing':
            // Automated chat logic for ongoing booking
            _startAutomatedOngoingChat(bookingId, data);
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

  Future<void> _startAutomatedOngoingChat(
    String bookingId,
    Map<String, dynamic> bookingData,
  ) async {
    try {
      final customerId = bookingData['customerId'] as String?;
      final hostId = bookingData['hostId'] as String?;
      if (customerId == null || hostId == null) return;

      // Fetch partner company name
      String partnerCompanyName = 'Our Service';
      try {
        final partnerDoc =
            await FirebaseFirestore.instance
                .collection('partners')
                .doc(hostId)
                .get();
        final partnerData = partnerDoc.data();
        if (partnerData != null &&
            partnerData['accountType'] == 'company' &&
            (partnerData['companyName']?.isNotEmpty ?? false)) {
          partnerCompanyName = partnerData['companyName'];
        }
      } catch (_) {}

      // Find or create conversation between partner and customer
      String? conversationId;
      final conversationsQuery =
          await FirebaseFirestore.instance
              .collection('conversations')
              .where('participants', arrayContains: hostId)
              .get();
      for (final doc in conversationsQuery.docs) {
        final data = doc.data();
        final participants = List<String>.from(data['participants'] ?? []);
        if (participants.contains(customerId)) {
          conversationId = doc.id;
          break;
        }
      }
      if (conversationId == null) {
        // Create new conversation
        final newConversation = await FirebaseFirestore.instance
            .collection('conversations')
            .add({
              'participants': [hostId, customerId],
              'participantsData': {
                hostId: {'name': partnerCompanyName},
                customerId: {'name': bookingData['customerName'] ?? 'Customer'},
              },
              'lastMessage': '',
              'lastMessageTimestamp': FieldValue.serverTimestamp(),
              'unreadCount': {hostId: 0, customerId: 0},
              'createdAt': FieldValue.serverTimestamp(),
            });
        conversationId = newConversation.id;
      }

      // Prepare messages
      final messages = [
        'Thank you for choosing $partnerCompanyName. We’re delighted to have you with us!',
        'Your booking has been successfully confirmed. We look forward to serving you.',
        'For your convenience, your chauffeur will arrive at your pickup location 30 minutes before your scheduled time.',
        'If you have any questions or special requests, please feel free to reach out. We’re here to help!',
      ];

      for (int i = 0; i < messages.length; i++) {
        final msg = messages[i];
        await FirebaseFirestore.instance
            .collection('conversations')
            .doc(conversationId)
            .collection('messages')
            .add({
              'text': msg,
              'senderId': hostId,
              'timestamp': FieldValue.serverTimestamp(),
              'type': 'system',
            });
        await FirebaseFirestore.instance
            .collection('conversations')
            .doc(conversationId)
            .update({
              'lastMessage': msg,
              'lastMessageTimestamp': FieldValue.serverTimestamp(),
            });
        if (i < messages.length - 1) {
          await Future.delayed(const Duration(seconds: 2));
        }
      }
    } catch (e) {
      // Optionally log error
    }
  }

  void dispose() {
    _bookingListener?.cancel();
  }
}
