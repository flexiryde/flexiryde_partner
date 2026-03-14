import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SupportTicket {
  final String id;
  final String partnerId;
  final String partnerName;
  final String partnerAvatarUrl;
  final String status; // 'pending', 'active', 'resolved'
  final String subject;
  final String lastMessage;
  final Timestamp lastMessageTimestamp;
  final Timestamp createdAt;
  final int unreadCountPartner;
  final int unreadCountAdmin;

  SupportTicket({
    required this.id,
    required this.partnerId,
    required this.partnerName,
    required this.partnerAvatarUrl,
    required this.status,
    required this.subject,
    required this.lastMessage,
    required this.lastMessageTimestamp,
    required this.createdAt,
    required this.unreadCountPartner,
    required this.unreadCountAdmin,
  });

  factory SupportTicket.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return SupportTicket(
      id: doc.id,
      partnerId: data['partnerId'] ?? '',
      partnerName: data['partnerName'] ?? 'Unknown Partner',
      partnerAvatarUrl: data['partnerAvatarUrl'] ?? '',
      status: data['status'] ?? 'pending',
      subject: data['subject'] ?? '',
      lastMessage: data['lastMessage'] ?? '',
      lastMessageTimestamp: data['lastMessageTimestamp'] ?? Timestamp.now(),
      createdAt: data['createdAt'] ?? Timestamp.now(),
      unreadCountPartner: data['unreadCountPartner'] ?? 0,
      unreadCountAdmin: data['unreadCountAdmin'] ?? 0,
    );
  }
}

class SupportMessage {
  final String id;
  final String senderId;
  final String senderType; // 'partner', 'admin'
  final String text;
  final Timestamp timestamp;
  final bool read;

  SupportMessage({
    required this.id,
    required this.senderId,
    required this.senderType,
    required this.text,
    required this.timestamp,
    required this.read,
  });

  factory SupportMessage.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return SupportMessage(
      id: doc.id,
      senderId: data['senderId'] ?? '',
      senderType: data['senderType'] ?? 'partner',
      text: data['text'] ?? '',
      timestamp: data['timestamp'] ?? Timestamp.now(),
      read: data['read'] ?? false,
    );
  }
}

class SupportService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get stream of tickets for current partner
  static Stream<List<SupportTicket>> getPartnerTickets() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value([]);

    return _firestore
        .collection('support_tickets')
        .where('partnerId', isEqualTo: user.uid)
        .orderBy('lastMessageTimestamp', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => SupportTicket.fromFirestore(doc))
              .toList();
        });
  }

  // Create a new support ticket
  static Future<String> createTicket(
    String subject,
    String initialMessage,
  ) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not logged in');

    final ticketRef = _firestore.collection('support_tickets').doc();
    final timestamp = Timestamp.now();

    await ticketRef.set({
      'partnerId': user.uid,
      'partnerName': user.displayName ?? 'Partner',
      'partnerAvatarUrl': user.photoURL ?? '',
      'status': 'pending',
      'subject': subject,
      'lastMessage': initialMessage,
      'lastMessageTimestamp': timestamp,
      'createdAt': timestamp,
      'unreadCountPartner': 0,
      'unreadCountAdmin': 1, // Start with 1 unread for admin
    });

    // Add initial message
    await ticketRef.collection('messages').add({
      'senderId': user.uid,
      'senderType': 'partner',
      'text': initialMessage,
      'timestamp': timestamp,
      'read': false,
    });

    return ticketRef.id;
  }

  // Send a message in an existing ticket
  static Future<void> sendMessage(String ticketId, String text) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not logged in');

    final timestamp = Timestamp.now();
    final ticketRef = _firestore.collection('support_tickets').doc(ticketId);

    // Add message
    await ticketRef.collection('messages').add({
      'senderId': user.uid,
      'senderType': 'partner',
      'text': text,
      'timestamp': timestamp,
      'read': false,
    });

    // Update ticket
    await ticketRef.update({
      'lastMessage': text,
      'lastMessageTimestamp': timestamp,
      'unreadCountAdmin': FieldValue.increment(1),
      // If ticket was resolved, reopen it to active? Or maybe keep it pending if partner replies?
      // Let's set it to 'pending' if partner replies, so admin sees it needs attention.
      // If it's already active, keep active. If resolved, move to pending.
      'status': 'pending',
    });
  }

  // Get stream of messages for a ticket
  static Stream<List<SupportMessage>> getTicketMessages(String ticketId) {
    return _firestore
        .collection('support_tickets')
        .doc(ticketId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => SupportMessage.fromFirestore(doc))
              .toList();
        });
  }

  // Mark ticket messages as read by partner
  static Future<void> markAsRead(String ticketId) async {
    final ticketRef = _firestore.collection('support_tickets').doc(ticketId);

    // Reset unread count for partner
    await ticketRef.update({'unreadCountPartner': 0});

    // Mark individual messages as read (optional, can be expensive if many messages)
    // We can rely on unreadCount for UI badges.
  }
}
