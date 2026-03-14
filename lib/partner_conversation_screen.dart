// ignore_for_file: avoid_print

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

// --- Data Model for a single Message ---
class Message {
  final String text;
  final String senderId;
  final Timestamp timestamp;
  final String? type; // 'system', 'user', etc.

  Message({required this.text, required this.senderId, required this.timestamp, this.type});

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

  const PartnerConversationScreen({
    super.key,
    required this.conversationId,
    required this.clientName,
    required this.clientAvatarUrl,
  });

  @override
  State<PartnerConversationScreen> createState() => _PartnerConversationScreenState();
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
      final conversationRef = FirebaseFirestore.instance.collection('conversations').doc(widget.conversationId);
      
      // Reset unread count for current user
      await conversationRef.update({
        'unreadCount.$_currentUserId': 0,
      });
    } catch (e) {
      print('Error marking conversation as read: $e');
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

    final conversationRef = FirebaseFirestore.instance.collection('conversations').doc(widget.conversationId);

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
          SnackBar(content: Text('Failed to send message: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: Colors.grey[900],
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundImage: widget.clientAvatarUrl.isNotEmpty ? NetworkImage(widget.clientAvatarUrl) : null,
              child: widget.clientAvatarUrl.isEmpty ? const Icon(Icons.person, color: Colors.white70) : null,
            ),
            const SizedBox(width: 12),
            Text(widget.clientName, style: theme.textTheme.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
      body: Column(
        children: [
          // Message List
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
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
                  return const Center(child: Text("No messages yet. Say hello!", style: TextStyle(color: Colors.white70)));
                }

                final messages = snapshot.data!.docs.map((doc) => Message.fromFirestore(doc)).toList();

                return ListView.builder(
                  reverse: true,
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16.0),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    final bool isSentByMe = message.senderId == _currentUserId;
                    final bool isSystemMessage = message.type == 'system';
                    return _buildMessageBubble(message, isSentByMe, isSystemMessage, theme);
                  },
                );
              },
            ),
          ),
          // Message Input Field
          _buildMessageInputBar(),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(Message message, bool isSentByMe, bool isSystemMessage, ThemeData theme) {
    if (isSystemMessage) {
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 8.0),
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        decoration: BoxDecoration(
          color: Colors.grey[800],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          message.text,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: Colors.grey[300],
            fontStyle: FontStyle.italic,
          ),
        ),
      );
    }

    return Align(
      alignment: isSentByMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4.0),
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
        decoration: BoxDecoration(
          color: isSentByMe ? Colors.white : Colors.grey[850],
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          message.text,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: isSentByMe ? Colors.black : Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildMessageInputBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
      decoration: BoxDecoration(color: Colors.grey[900]),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.grey[800],
                  borderRadius: BorderRadius.circular(24.0),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          hintText: 'Type a message...',
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(horizontal: 16.0),
                        ),
                        onSubmitted: (text) => _sendMessage(),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.mic, color: Colors.grey[400]),
                      onPressed: () {},
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8.0),
            IconButton(
              icon: const Icon(Icons.send_rounded, color: Colors.white),
              onPressed: _sendMessage,
            ),
          ],
        ),
      ),
    );
  }
}
