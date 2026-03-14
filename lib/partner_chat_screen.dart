// ignore_for_file: use_build_context_synchronously, avoid_print

import 'partner_conversation_screen.dart';
import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'partner_profile_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'order_screen.dart';
import 'theme/app_theme.dart';
import 'widgets/partner_bottom_nav_bar.dart';
// Remove flutter_screenutil and responsive_builder imports

// --- Data Model for a Chat Conversation ---
class ChatConversation {
  final String conversationId;
  final String customerName;
  final String lastMessage;
  final String clientAvatarUrl;
  final Timestamp lastMessageTimestamp;
  final int unreadCount;

  ChatConversation({
    required this.conversationId,
    required this.customerName,
    required this.lastMessage,
    required this.clientAvatarUrl,
    required this.lastMessageTimestamp,
    required this.unreadCount,
  });

  factory ChatConversation.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    final currentUser = FirebaseAuth.instance.currentUser;
    final partnerId = currentUser?.uid ?? '';

    String determinedcustomerName = 'Unknown Client';
    String determinedClientAvatar = '';
    if (data['participantsData'] != null && data['participantsData'] is Map) {
      final pd = data['participantsData'] as Map<String, dynamic>;
      final others = pd.entries.where((e) => e.key != partnerId).toList();
      MapEntry<String, dynamic>? customerEntry;
      if (others.isNotEmpty) {
        customerEntry = others.firstWhere(
          (e) => e.value['type'] == 'customer' || e.value['type'] == null,
          orElse: () => others.first,
        );
      }
      if (customerEntry != null) {
        determinedcustomerName =
            customerEntry.value['name'] ??
            customerEntry.value['displayName'] ??
            'Unknown Client';
        determinedClientAvatar = customerEntry.value['avatarUrl'] ?? '';
      }
    }

    return ChatConversation(
      conversationId: doc.id,
      customerName: determinedcustomerName,
      lastMessage: data['lastMessage'] ?? '',
      clientAvatarUrl: determinedClientAvatar,
      lastMessageTimestamp: data['lastMessageTimestamp'] ?? Timestamp.now(),
      unreadCount: data['unreadCount']?[partnerId] ?? 0,
    );
  }
}

class PartnerChatScreen extends StatefulWidget {
  const PartnerChatScreen({super.key});

  @override
  State<PartnerChatScreen> createState() => _PartnerChatScreenState();
}

class _PartnerChatScreenState extends State<PartnerChatScreen>
    with TickerProviderStateMixin {
  final int _currentIndex = 1; // This is the 'Chat' tab
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  // Search functionality
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;
  List<ChatConversation> _allConversations = [];
  List<ChatConversation> _filteredConversations = [];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic),
    );

    _animationController.forward();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _animationController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase().trim();
    setState(() {
      _isSearching = query.isNotEmpty;
      if (query.isEmpty) {
        _filteredConversations = _allConversations;
      } else {
        _filteredConversations =
            _allConversations
                .where(
                  (conversation) =>
                      conversation.customerName.toLowerCase().contains(query),
                )
                .toList();
      }
    });
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _isSearching = false;
      _filteredConversations = _allConversations;
    });
  }

  void _onBottomNavTapped(int index) {
    if (index == _currentIndex) return;
    Widget page;
    switch (index) {
      case 0:
        page = const HomeScreen();
        break;
      case 2:
        page = const OrderScreen();
        break;
      case 3:
        page = const PartnerProfileScreen();
        break;
      default:
        return;
    }
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => page),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryColor,
        elevation: 0,
        automaticallyImplyLeading: false,
        title:
            _isSearching
                ? _buildSearchField(context)
                : FadeTransition(
                  opacity: _fadeAnimation,
                  child: Text(
                    'Messages',
                    style: AppTheme.textTheme.titleLarge?.copyWith(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
        centerTitle: true,
        actions: [
          FadeTransition(
            opacity: _fadeAnimation,
            child: IconButton(
              icon: Icon(
                _isSearching ? Icons.close : Icons.search,
                color: AppTheme.textPrimary,
                size: 24,
              ),
              onPressed: () {
                if (_isSearching) {
                  _clearSearch();
                } else {
                  setState(() => _isSearching = true);
                }
              },
            ),
          ),
        ],
        toolbarHeight: kToolbarHeight,
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: SlideTransition(
          position: _slideAnimation,
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 600),
              padding: const EdgeInsets.symmetric(horizontal: 0),
              child: _buildChatList(context),
            ),
          ),
        ),
      ),
      bottomNavigationBar: const PartnerBottomNavBar(currentIndex: 1),
    );
  }

  Widget _buildSearchField(BuildContext context) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.accentColor.withOpacity(0.3)),
      ),
      child: TextField(
        controller: _searchController,
        style: AppTheme.textTheme.bodyMedium?.copyWith(
          color: AppTheme.textPrimary,
        ),
        decoration: AppTheme.inputDecoration.copyWith(
          hintText: 'Search conversations...',
          prefixIcon: Icon(
            Icons.search,
            color: AppTheme.textTertiary,
            size: 20,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 0,
          ),
        ),
        autofocus: true,
      ),
    );
  }

  Widget _buildChatList(BuildContext context) {
    final partnerId = FirebaseAuth.instance.currentUser?.uid;
    if (partnerId == null) {
      return _buildAuthRequiredState(context);
    }
    return StreamBuilder<QuerySnapshot>(
      stream:
          FirebaseFirestore.instance
              .collection('conversations')
              .where('participants', arrayContains: partnerId)
              .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildLoadingState(context);
        }
        if (snapshot.hasError) {
          return _buildErrorState(context);
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyState(context);
        }
        final conversations =
            snapshot.data!.docs
                .map((doc) => ChatConversation.fromFirestore(doc))
                .toList();
        conversations.sort(
          (a, b) => b.lastMessageTimestamp.compareTo(a.lastMessageTimestamp),
        );
        _allConversations = conversations;
        if (!_isSearching) {
          _filteredConversations = conversations;
        }
        if (_isSearching && _filteredConversations.isEmpty) {
          return _buildSearchEmptyState(context);
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: _filteredConversations.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final conversation = _filteredConversations[index];
            return _buildAnimatedConversationCard(context, conversation, index);
          },
        );
      },
    );
  }

  Widget _buildAnimatedConversationCard(
    BuildContext context,
    ChatConversation conversation,
    int index,
  ) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(
          parent: _animationController,
          curve: Interval(
            index /
                (_filteredConversations.isNotEmpty
                    ? _filteredConversations.length
                    : 1),
            1.0,
            curve: Curves.easeIn,
          ),
        ),
      ),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.3),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Interval(
              index /
                  (_filteredConversations.isNotEmpty
                      ? _filteredConversations.length
                      : 1),
              1.0,
              curve: Curves.easeOutCubic,
            ),
          ),
        ),
        child: _buildConversationCard(context, conversation),
      ),
    );
  }

  Widget _buildAuthRequiredState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.lock_outline,
                size: 48,
                color: AppTheme.textTertiary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Please sign in to view chats',
              style: AppTheme.textTheme.bodyLarge?.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: AppTheme.accentColor),
          const SizedBox(height: 16),
          Text(
            'Loading conversations...',
            style: AppTheme.textTheme.bodyLarge?.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, size: 64, color: AppTheme.errorColor),
          const SizedBox(height: 16),
          Text(
            'Something went wrong',
            style: AppTheme.textTheme.bodyLarge?.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Please try again later',
            style: AppTheme.textTheme.bodyMedium?.copyWith(
              color: AppTheme.textTertiary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 20,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: Icon(
                Icons.chat_bubble_outline_rounded,
                size: 64,
                color: AppTheme.textTertiary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'No Messages Yet',
              style: AppTheme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'This is where your conversations with clients will appear.',
              textAlign: TextAlign.center,
              style: AppTheme.textTheme.bodyLarge?.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.accentColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppTheme.accentColor.withOpacity(0.3),
                ),
              ),
              child: Text(
                'Messages will appear automatically',
                style: AppTheme.textTheme.bodySmall?.copyWith(
                  color: AppTheme.accentColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 20,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: Icon(
                Icons.search_off_rounded,
                size: 64,
                color: AppTheme.textTertiary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'No conversations found',
              style: AppTheme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Try searching with a different name',
              textAlign: TextAlign.center,
              style: AppTheme.textTheme.bodyLarge?.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConversationCard(
    BuildContext context,
    ChatConversation conversation,
  ) {
    final timeAgo = _getTimeAgo(conversation.lastMessageTimestamp.toDate());
    return Container(
      decoration: AppTheme.cardDecoration,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder:
                  (context) => PartnerConversationScreen(
                    conversationId: conversation.conversationId,
                    clientName: conversation.customerName,
                    clientAvatarUrl: conversation.clientAvatarUrl,
                  ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Avatar
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: CircleAvatar(
                  radius: 28,
                  backgroundColor: AppTheme.surfaceColor,
                  backgroundImage:
                      conversation.clientAvatarUrl.isNotEmpty
                          ? NetworkImage(conversation.clientAvatarUrl)
                          : null,
                  child:
                      conversation.clientAvatarUrl.isEmpty
                          ? Icon(
                            Icons.person,
                            color: AppTheme.textTertiary,
                            size: 28,
                          )
                          : null,
                ),
              ),
              const SizedBox(width: 16),
              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            conversation.customerName,
                            style: AppTheme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          timeAgo,
                          style: AppTheme.textTheme.bodySmall?.copyWith(
                            color: AppTheme.textTertiary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            conversation.lastMessage,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.textTheme.bodyMedium?.copyWith(
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ),
                        if (conversation.unreadCount > 0) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.accentColor,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              conversation.unreadCount.toString(),
                              style: AppTheme.textTheme.bodySmall?.copyWith(
                                color: AppTheme.primaryColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                color: AppTheme.textTertiary,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);
    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }
}
