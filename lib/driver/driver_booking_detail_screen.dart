import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../partner_conversation_screen.dart';
import '../models/unified_booking_model.dart';
import '../services/order_service.dart';
import '../theme/app_theme.dart';
import '../theme/app_widgets.dart';
import 'trip_pin_verification_sheet.dart';

class DriverBookingDetailScreen extends StatefulWidget {
  final String bookingId;

  const DriverBookingDetailScreen({super.key, required this.bookingId});

  @override
  State<DriverBookingDetailScreen> createState() =>
      _DriverBookingDetailScreenState();
}

class _DriverBookingDetailScreenState extends State<DriverBookingDetailScreen> {
  bool _isActionLoading = false;

  Future<void> _launchPhoneCall(String phoneNumber) async {
    final Uri phoneUri = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(phoneUri)) {
      await launchUrl(phoneUri);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not launch phone dialer'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _showPinVerificationSheet(UnifiedBooking booking) {
    // If PIN is missing (e.g. legacy test booking), fallback to '0000'
    final expected =
        (booking.pinCode != null && booking.pinCode!.isNotEmpty)
            ? booking.pinCode!
            : '0000';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (context) => TripPinVerificationSheet(
            bookingId: widget.bookingId,
            expectedPin: expected,
          ),
    ).then((success) {
      if (success == true && mounted) {
        HapticFeedback.mediumImpact();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ride started successfully!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    });
  }

  Future<void> _showEndRideDialog(UnifiedBooking booking) async {
    HapticFeedback.mediumImpact();

    final confirm = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final isDark = theme.brightness == Brightness.dark;

        return Dialog(
          backgroundColor: isDark ? const Color(0xFF1A1A1A) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Icon
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppColors.error.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.flag_rounded,
                    color: AppColors.error,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 20),

                // Title
                Text(
                  'End Ride?',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                  ),
                ),
                const SizedBox(height: 12),

                // Description
                Text(
                  'Are you sure you want to end this ride? This action cannot be undone and the booking will be marked as completed.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color:
                        isDark
                            ? const Color(0xFFB3B3B3)
                            : const Color(0xFF6B7280),
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 8),

                // Trip info
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color:
                        isDark
                            ? Colors.white.withOpacity(0.05)
                            : const Color(0xFFF8F9FA),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.directions_car,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${booking.carBrand} ${booking.carModel}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color:
                                isDark ? Colors.white : const Color(0xFF1A1A1A),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor:
                              isDark ? Colors.white : const Color(0xFF1A1A1A),
                          side: BorderSide(
                            color:
                                isDark
                                    ? const Color(0xFF2C2C2C)
                                    : const Color(0xFFE8E8E8),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.error,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                        child: const Text(
                          'Yes, End Ride',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    if (confirm == true && mounted) {
      setState(() => _isActionLoading = true);
      try {
        HapticFeedback.heavyImpact();
        await OrderService.completeRide(widget.bookingId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Text('Ride completed successfully!'),
                ],
              ),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
            ),
          );
          Navigator.pop(context);
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isActionLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to end ride: $e'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream:
          FirebaseFirestore.instance
              .collection('bookings')
              .doc(widget.bookingId)
              .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return Scaffold(
            backgroundColor: context.backgroundColor,
            appBar: AppBar(
              backgroundColor: context.backgroundColor,
              elevation: 0,
            ),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        if (!snapshot.hasData ||
            snapshot.data == null ||
            snapshot.data!.data() == null) {
          return Scaffold(
            backgroundColor: context.backgroundColor,
            appBar: AppBar(
              backgroundColor: context.backgroundColor,
              elevation: 0,
            ),
            body: Center(
              child: Text(
                'Booking not found.',
                style: TextStyle(color: context.textPrimary),
              ),
            ),
          );
        }

        final b = UnifiedBooking.fromFirestore(snapshot.data!);
        return _buildContent(b);
      },
    );
  }

  Widget _buildContent(UnifiedBooking b) {
    final theme = Theme.of(context);
    // Determine status banner
    Color bannerColor;
    String bannerText;
    IconData bannerIcon;

    switch (b.status) {
      case UnifiedBookingStatus.ongoing:
        bannerColor = AppColors.success;
        bannerText = 'RIDE IN PROGRESS';
        bannerIcon = Icons.directions_car;
        break;
      case UnifiedBookingStatus.completed:
        bannerColor = Colors.blue;
        bannerText = 'RIDE COMPLETED';
        bannerIcon = Icons.check_circle;
        break;
      default:
        bannerColor = AppColors.primary;
        bannerText = 'UPCOMING RIDE';
        bannerIcon = Icons.schedule;
    }

    return Scaffold(
      backgroundColor: context.backgroundColor,
      appBar: AppBar(
        title: Text(
          'Assignment Details',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: context.textPrimary,
          ),
        ),
        backgroundColor: context.backgroundColor,
        elevation: 0,
        iconTheme: IconThemeData(color: context.textPrimary),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Status Banner
            Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              decoration: BoxDecoration(
                color: bannerColor.withOpacity(0.1),
                borderRadius: AppRadius.mdAll,
                border: Border.all(color: bannerColor.withOpacity(0.4)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(bannerIcon, size: 20, color: bannerColor),
                  const SizedBox(width: 8),
                  Text(
                    bannerText,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: bannerColor,
                      letterSpacing: 1.2,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'ID: ${widget.bookingId.length > 8 ? widget.bookingId.substring(0, 8) : widget.bookingId}...',
              style: TextStyle(fontSize: 12, color: context.textSecondary),
            ),

            const SizedBox(height: 24),

            // Customer Card
            Text(
              'Customer Information',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              color: context.cardColor,
              shape: RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: context.dividerColor,
                          child: Icon(
                            Icons.person,
                            color: context.textSecondary,
                            size: 30,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                b.customerName.isNotEmpty
                                    ? b.customerName
                                    : 'Customer',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                  color: context.textPrimary,
                                ),
                              ),
                              if (b.customerPhone.isNotEmpty)
                                Text(
                                  b.customerPhone,
                                  style: TextStyle(
                                    color: context.textSecondary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: AppButton.outline(
                            text: 'Call',
                            icon: Icons.phone,
                            onPressed: () {
                              if (b.customerPhone.isNotEmpty) {
                                _launchPhoneCall(b.customerPhone);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: AppButton.secondary(
                            text: 'Message',
                            icon: Icons.chat_bubble_outline,
                            onPressed: () => _openChat(b),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Trip Details Card
            Text(
              'Trip Details',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              color: context.cardColor,
              shape: RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildDetailRow(
                      Icons.directions_car,
                      'Vehicle',
                      '${b.carBrand} ${b.carModel}',
                      context,
                    ),
                    const Divider(height: 24),
                    _buildDetailRow(
                      Icons.calendar_today,
                      'Duration',
                      '${DateFormat('MMM d, h:mm a').format(b.startDate)} - ${DateFormat('MMM d, h:mm a').format(b.endDate)}',
                      context,
                    ),
                    if (b.pickupTime?.isNotEmpty == true) ...[
                      const Divider(height: 24),
                      _buildDetailRow(
                        Icons.access_time,
                        'Pickup Time',
                        b.pickupTime!,
                        context,
                      ),
                    ],
                    if (b.pickupLocation?.isNotEmpty == true) ...[
                      const Divider(height: 24),
                      _buildDetailRow(
                        Icons.my_location,
                        'Pickup Location',
                        b.pickupLocation!,
                        context,
                      ),
                    ],
                    if (b.dropoffLocation?.isNotEmpty == true) ...[
                      const Divider(height: 24),
                      _buildDetailRow(
                        Icons.location_on,
                        'Dropoff Location',
                        b.dropoffLocation!,
                        context,
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 32),

            // Action Buttons
            if (_isActionLoading)
              const Center(child: CircularProgressIndicator())
            else if (b.status == UnifiedBookingStatus.confirmed)
              AppButton.primary(
                text: 'Start Ride (Verify PIN)',
                icon: Icons.lock_outline,
                onPressed: () => _showPinVerificationSheet(b),
              )
            else if (b.status == UnifiedBookingStatus.ongoing)
              AppButton.primary(
                text: 'End Ride',
                icon: Icons.flag_rounded,
                onPressed: () => _showEndRideDialog(b),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _openChat(UnifiedBooking b) async {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null) return;

    setState(() => _isActionLoading = true);

    try {
      final querySnapshot =
          await FirebaseFirestore.instance
              .collection('conversations')
              .where('participants', arrayContains: currentUserId)
              .get();

      String? convId;
      for (var doc in querySnapshot.docs) {
        final data = doc.data();
        final docParticipants = List<String>.from(data['participants'] ?? []);
        if (docParticipants.contains(b.customerId)) {
          convId = doc.id;
          break;
        }
      }

      if (convId == null) {
        final newConvRef = await FirebaseFirestore.instance
            .collection('conversations')
            .add({
              'participants': [currentUserId, b.customerId],
              'participantsData': {
                currentUserId: {'type': 'driver'},
                b.customerId: {
                  'type': 'customer',
                  'name': b.customerName,
                  'phone': b.customerPhone,
                },
              },
              'lastMessage': '',
              'lastMessageTimestamp': FieldValue.serverTimestamp(),
              'unreadCount': {currentUserId: 0, b.customerId: 0},
              'createdAt': FieldValue.serverTimestamp(),
            });
        convId = newConvRef.id;
      }

      if (mounted) {
        setState(() => _isActionLoading = false);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder:
                (context) => PartnerConversationScreen(
                  conversationId: convId!,
                  clientName: b.customerName,
                  clientAvatarUrl: '',
                  clientId: b.customerId,
                ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isActionLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error opening chat: $e',
              style: const TextStyle(color: Colors.white),
            ),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Widget _buildDetailRow(
    IconData icon,
    String title,
    String value,
    BuildContext context,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.primary, size: 20),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(color: context.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 15,
                  color: context.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
