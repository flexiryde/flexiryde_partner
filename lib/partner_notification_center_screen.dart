import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'services/notification_service.dart';
import 'theme/app_theme.dart';
import 'order_screen.dart';
// Remove flutter_screenutil and responsive_builder imports
// import 'package:elites_chauffeur_partner/services/notification_service.dart';
// import 'package:elites_chauffeur_partner/theme/app_theme.dart';
// import 'package:elites_chauffeur_partner/order_screen.dart';

class PartnerNotificationCenterScreen extends StatefulWidget {
  const PartnerNotificationCenterScreen({super.key});

  @override
  State<PartnerNotificationCenterScreen> createState() =>
      _PartnerNotificationCenterScreenState();
}

class _PartnerNotificationCenterScreenState
    extends State<PartnerNotificationCenterScreen> {
  String? _partnerId;

  @override
  void initState() {
    super.initState();
    _partnerId = FirebaseAuth.instance.currentUser?.uid;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text(
          'Notifications',
          style: AppTheme.textTheme.headlineSmall?.copyWith(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: AppTheme.backgroundColor,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.done_all, color: AppTheme.accentColor, size: 24),
            onPressed: _markAllAsRead,
            tooltip: 'Mark all as read',
          ),
        ],
      ),
      body:
          _partnerId == null
              ? Center(
                child: CircularProgressIndicator(color: AppTheme.accentColor),
              )
              : StreamBuilder<QuerySnapshot>(
                stream: NotificationService.getUserNotifications(_partnerId!),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(
                      child: CircularProgressIndicator(
                        color: AppTheme.accentColor,
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.error_outline,
                            color: AppTheme.errorColor,
                            size: 48,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Failed to load notifications',
                            style: AppTheme.textTheme.bodyLarge?.copyWith(
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  final notifications = snapshot.data?.docs ?? [];

                  if (notifications.isEmpty) {
                    return _buildEmptyState();
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: notifications.length,
                    separatorBuilder:
                        (context, index) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final notification = notifications[index];
                      final data = notification.data() as Map<String, dynamic>;
                      return _buildNotificationCard(notification.id, data);
                    },
                  );
                },
              ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppTheme.cardColor,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              Icons.notifications_none,
              size: 64,
              color: AppTheme.textTertiary,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'No Notifications',
            style: AppTheme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'You have no notifications at the moment.',
            textAlign: TextAlign.center,
            style: AppTheme.textTheme.bodyLarge?.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationCard(
    String notificationId,
    Map<String, dynamic> data,
  ) {
    final title = data['title'] ?? '';
    final message = data['message'] ?? '';
    final type = data['type'] ?? '';
    final isRead = data['isRead'] ?? false;
    final createdAt = data['createdAt'] as Timestamp?;
    final orderId = data['orderId'];

    return GestureDetector(
      onTap: () => _handleNotificationTap(notificationId, data),
      child: Container(
        decoration: AppTheme.cardDecoration.copyWith(
          color:
              isRead
                  ? AppTheme.cardColor
                  : AppTheme.accentColor.withOpacity(0.1),
          border:
              isRead
                  ? null
                  : Border.all(color: AppTheme.accentColor.withOpacity(0.3)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Notification icon
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _getNotificationColor(type).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  _getNotificationIcon(type),
                  color: _getNotificationColor(type),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              // Notification content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: AppTheme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ),
                        if (!isRead)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: AppTheme.accentColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      message,
                      style: AppTheme.textTheme.bodyMedium?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    if (createdAt != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _formatTimestamp(createdAt),
                        style: AppTheme.textTheme.bodySmall?.copyWith(
                          color: AppTheme.textTertiary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              // Action button
              if (orderId != null)
                IconButton(
                  icon: Icon(
                    Icons.arrow_forward_ios,
                    color: AppTheme.textTertiary,
                    size: 16,
                  ),
                  onPressed: () => _navigateToOrder(orderId),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getNotificationColor(String type) {
    switch (type) {
      case 'new_request':
      case 'booking_approved':
        return AppTheme.successColor;
      case 'payment_received':
        return AppTheme.accentColor;
      case 'ride_started':
      case 'ride_ended':
        return Colors.blue;
      case 'booking_rejected':
      case 'booking_cancelled':
        return AppTheme.errorColor;
      default:
        return AppTheme.infoColor;
    }
  }

  IconData _getNotificationIcon(String type) {
    switch (type) {
      case 'new_request':
        return Icons.add_circle;
      case 'booking_approved':
        return Icons.check_circle;
      case 'payment_received':
        return Icons.payment;
      case 'ride_started':
        return Icons.play_circle;
      case 'ride_ended':
        return Icons.stop_circle;
      case 'booking_rejected':
        return Icons.cancel;
      case 'booking_cancelled':
        return Icons.close;
      default:
        return Icons.notifications;
    }
  }

  String _formatTimestamp(Timestamp timestamp) {
    final now = DateTime.now();
    final notificationTime = timestamp.toDate();
    final difference = now.difference(notificationTime);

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

  void _handleNotificationTap(
    String notificationId,
    Map<String, dynamic> data,
  ) async {
    // Mark as read if not already read
    if (!(data['isRead'] ?? false)) {
      await NotificationService.markAsRead(notificationId);
    }

    // Navigate to order if orderId is present
    final orderId = data['orderId'];
    if (orderId != null) {
      _navigateToOrder(orderId);
    }
  }

  void _navigateToOrder(String orderId) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const OrderScreen()),
    );
  }

  Future<void> _markAllAsRead() async {
    if (_partnerId != null) {
      await NotificationService.markAllAsRead(_partnerId!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('All notifications marked as read'),
            backgroundColor: AppTheme.successColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    }
  }
}
