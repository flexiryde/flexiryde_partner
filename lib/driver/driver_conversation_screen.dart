// ignore_for_file: avoid_print

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'package:intl/intl.dart';

// --- Data Model for a single Message ---
class Message {
  final String text;
  final String senderId;
  final Timestamp timestamp;
  final String? type; // 'system', 'user', etc.

  Message({
    required this.text,
    required this.senderId,
    required this.timestamp,
    this.type,
  });

  factory Message.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return Message(
      text: data['text'] ?? '',
      senderId: data['senderId'] ?? '',
      timestamp: data['timestamp'] ?? Timestamp.now(),
      type: data['type'],
    );
  }
}

// --- Partner Conversation Screen Widget ---
class PartnerConversationScreen extends StatefulWidget {
  final String conversationId;
  final String clientName;
  final String clientAvatarUrl;
  final String? clientId; // Added for fetching customer ID

  const PartnerConversationScreen({
    super.key,
    required this.conversationId,
    required this.clientName,
    required this.clientAvatarUrl,
    this.clientId,
  });

  @override
  State<PartnerConversationScreen> createState() =>
      _PartnerConversationScreenState();
}

class _PartnerConversationScreenState extends State<PartnerConversationScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final String? _currentUserId = FirebaseAuth.instance.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    // Mark conversation as read when opened
    _markConversationAsRead();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _markConversationAsRead() async {
    if (_currentUserId == null) return;

    try {
      final conversationRef = FirebaseFirestore.instance
          .collection('conversations')
          .doc(widget.conversationId);

      // Reset unread count for current user
      await conversationRef.update({'unreadCount.$_currentUserId': 0});
    } catch (e) {
      // Remove: print('Error marking conversation as read: $e');
    }
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;
    if (_currentUserId == null) return;

    final messageText = _messageController.text.trim();
    _messageController.clear();

    final messageData = {
      'text': messageText,
      'senderId': _currentUserId,
      'timestamp': FieldValue.serverTimestamp(),
      'type': 'user',
    };

    final conversationRef = FirebaseFirestore.instance
        .collection('conversations')
        .doc(widget.conversationId);

    try {
      // Add the new message to the 'messages' sub-collection
      await conversationRef.collection('messages').add(messageData);

      // Update the parent conversation document with the last message details
      await conversationRef.update({
        'lastMessage': messageText,
        'lastMessageTimestamp': FieldValue.serverTimestamp(),
        // Reset unread count for current user (sender)
        'unreadCount.$_currentUserId': 0,
      });

      // Scroll to the bottom of the list
      _scrollController.animateTo(
        0.0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    } catch (e) {
      // Show error message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to send message: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Helper to extract customer info and id from conversation data
  Map<String, dynamic> _getCustomerInfo(
    Map<String, dynamic> data,
    String? myId,
    String fallbackName,
    String fallbackAvatar,
    String fallbackId,
  ) {
    if (data['participantsData'] != null && data['participantsData'] is Map) {
      final pd = data['participantsData'] as Map<String, dynamic>;
      final others = pd.entries.where((e) => e.key != myId).toList();
      MapEntry<String, dynamic>? customerEntry;
      if (others.isNotEmpty) {
        customerEntry = others.firstWhere(
          (e) => e.value['type'] == 'customer' || e.value['type'] == null,
          orElse: () => others.first,
        );
      }
      if (customerEntry != null) {
        return {
          'name': customerEntry.value['name'] ?? fallbackName,
          'avatarUrl': customerEntry.value['avatarUrl'] ?? fallbackAvatar,
          'id': customerEntry.key ?? fallbackId,
        };
      }
    }
    return {
      'name': fallbackName,
      'avatarUrl': fallbackAvatar,
      'id': fallbackId,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: context.backgroundColor,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: StreamBuilder<DocumentSnapshot>(
          stream:
              FirebaseFirestore.instance
                  .collection('conversations')
                  .doc(widget.conversationId)
                  .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return AppBar(
                backgroundColor: context.backgroundColor,
                elevation: 0,
                title: Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: context.surfaceColor,
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 80,
                      height: 16,
                      color: context.surfaceColor,
                    ),
                  ],
                ),
              );
            }
            String name = widget.clientName;
            String avatarUrl = widget.clientAvatarUrl;
            String subtitle = '';
            String customerId = widget.clientId ?? '';
            if (snapshot.hasData && snapshot.data!.exists) {
              final data = snapshot.data!.data() as Map<String, dynamic>;
              final info = _getCustomerInfo(
                data,
                _currentUserId,
                name,
                avatarUrl,
                customerId,
              );
              name = info['name'] ?? name;
              avatarUrl = info['avatarUrl'] ?? avatarUrl;
              customerId = info['id'] ?? customerId;
            }
            return StreamBuilder<DocumentSnapshot>(
              stream:
                  customerId.isNotEmpty
                      ? FirebaseFirestore.instance
                          .collection('users')
                          .doc(customerId)
                          .snapshots()
                      : null,
              builder: (context, userSnap) {
                bool isOnline = false;
                DateTime? lastSeen;
                if (userSnap.hasData && userSnap.data!.exists) {
                  final userData =
                      userSnap.data!.data() as Map<String, dynamic>;
                  isOnline = userData['isOnline'] == true;
                  if (userData['lastSeen'] != null) {
                    lastSeen = (userData['lastSeen'] as Timestamp).toDate();
                  }
                }
                Widget statusWidget;
                if (userSnap.connectionState == ConnectionState.waiting) {
                  statusWidget = Container(
                    width: 60,
                    height: 12,
                    color: context.surfaceColor,
                    margin: const EdgeInsets.only(top: 4),
                  );
                } else if (isOnline) {
                  statusWidget = Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: Colors.green,
                          shape: BoxShape.circle,
                        ),
                        margin: const EdgeInsets.only(right: 6),
                      ),
                      Text(
                        'Online',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.green,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  );
                } else if (lastSeen != null) {
                  final formatted = DateFormat(
                    'MMM d, h:mm a',
                  ).format(lastSeen);
                  statusWidget = Text(
                    'Last seen $formatted',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.textSecondary,
                      fontWeight: FontWeight.w400,
                    ),
                  );
                } else {
                  statusWidget = const SizedBox.shrink();
                }
                return AppBar(
                  backgroundColor: context.backgroundColor,
                  elevation: 0,
                  iconTheme: IconThemeData(color: context.textPrimary),
                  title: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundImage:
                            avatarUrl.isNotEmpty
                                ? NetworkImage(avatarUrl)
                                : null,
                        backgroundColor: context.surfaceColor,
                        child:
                            avatarUrl.isEmpty
                                ? Icon(
                                  Icons.person,
                                  color: context.textSecondary,
                                )
                                : null,
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: Theme.of(
                              context,
                            ).textTheme.titleMedium?.copyWith(
                              color: context.textPrimary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          statusWidget,
                        ],
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream:
            FirebaseFirestore.instance
                .collection('conversations')
                .doc(widget.conversationId)
                .snapshots(),
        builder: (context, convoSnap) {
          String name = widget.clientName;
          String avatarUrl = widget.clientAvatarUrl;
          if (convoSnap.hasData && convoSnap.data!.exists) {
            final data = convoSnap.data!.data() as Map<String, dynamic>;
            final info = _getCustomerInfo(
              data,
              _currentUserId,
              name,
              avatarUrl,
              widget.clientId ?? '',
            );
            name = info['name']!;
            avatarUrl = info['avatarUrl']!;
          }
          return Column(
            children: [
              // Message List
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream:
                      FirebaseFirestore.instance
                          .collection('conversations')
                          .doc(widget.conversationId)
                          .collection('messages')
                          .orderBy('timestamp', descending: true)
                          .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return Center(
                        child: Text(
                          "No messages yet. Say hello!",
                          style: TextStyle(color: context.textSecondary),
                        ),
                      );
                    }
                    final messages =
                        snapshot.data!.docs
                            .map((doc) => Message.fromFirestore(doc))
                            .toList();
                    return ListView.builder(
                      reverse: true,
                      controller: _scrollController,
                      padding: const EdgeInsets.all(16.0),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final message = messages[index];
                        final bool isSentByMe =
                            message.senderId == _currentUserId;
                        final bool isSystemMessage = message.type == 'system';
                        return _buildMessageBubble(
                          message,
                          isSentByMe,
                          isSystemMessage,
                          theme,
                          name,
                          avatarUrl,
                        );
                      },
                    );
                  },
                ),
              ),
              // Message Input Field
              _buildMessageInputBar(theme),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMessageBubble(
    Message message,
    bool isSentByMe,
    bool isSystemMessage,
    ThemeData theme,
    String customerName,
    String customerAvatarUrl,
  ) {
    if (isSystemMessage) {
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 8.0),
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          message.text,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: context.textSecondary,
            fontStyle: FontStyle.italic,
          ),
        ),
      );
    }
    if (!isSentByMe) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundImage:
                customerAvatarUrl.isNotEmpty
                    ? NetworkImage(customerAvatarUrl)
                    : null,
            backgroundColor: context.surfaceColor,
            child:
                customerAvatarUrl.isEmpty
                    ? Icon(Icons.person, color: context.textSecondary, size: 18)
                    : null,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  customerName,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: context.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Container(
                  margin: const EdgeInsets.only(top: 2, bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 10.0,
                  ),
                  decoration: BoxDecoration(
                    color: context.cardColor,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    message.text,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: context.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }
    // Sent by me
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4.0),
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.10),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Text(
          message.text,
          style: theme.textTheme.bodyLarge?.copyWith(
            color:
                Colors
                    .black, // Since primary is usually gold/yellow, dark text works well. Alternatively use the theme's onPrimary concept if applicable.
          ),
        ),
      ),
    );
  }

  Widget _buildMessageInputBar(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
      decoration: BoxDecoration(
        color: context.backgroundColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: context.surfaceColor,
                  borderRadius: BorderRadius.circular(24.0),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: context.textPrimary,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Type a message...',
                          hintStyle: theme.textTheme.bodySmall?.copyWith(
                            color: context.textTertiary,
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16.0,
                          ),
                        ),
                        onSubmitted: (text) => _sendMessage(),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.mic, color: context.textTertiary),
                      onPressed: () {},
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8.0),
            IconButton(
              icon: const Icon(Icons.send_rounded, color: AppColors.primary),
              onPressed: _sendMessage,
            ),
          ],
        ),
      ),
    );
  }
}
