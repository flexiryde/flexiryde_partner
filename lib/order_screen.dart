import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'models/unified_booking_model.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'services/order_service.dart';
import 'widgets/partner_bottom_nav_bar.dart';
import '../booking_request_details_screen.dart';

class OrderScreen extends StatefulWidget {
  const OrderScreen({super.key});

  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final User? _user = FirebaseAuth.instance.currentUser;

  final List<String> _statusTabs = [
    'All',
    'Pending',
    'Awaiting Payment',
    'Confirmed',
    'Ongoing',
    'Completed',
    'Rejected',
  ];

  final List<UnifiedBookingStatus?> _statusValues = [
    null, // All
    UnifiedBookingStatus.pending,
    UnifiedBookingStatus.awaitingPayment,
    UnifiedBookingStatus.confirmed,
    UnifiedBookingStatus.ongoing,
    UnifiedBookingStatus.completed,
    UnifiedBookingStatus.rejected,
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _statusTabs.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_user == null) {
      return Scaffold(
        backgroundColor: theme.colorScheme.surface,
        appBar: AppBar(
          backgroundColor: theme.colorScheme.surface,
          elevation: 0,
          leading: Padding(
            padding: const EdgeInsets.only(left: 16.0),
            child: Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.background,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: Icon(
                  Icons.arrow_back_ios_new,
                  color: theme.colorScheme.onSurface,
                  size: 18,
                ),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ),
          title: Text(
            'Booking Management',
            style: theme.textTheme.titleLarge?.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.bold,
            ),
          ),
          centerTitle: true,
        ),
        body: const Center(
          child: Text('Please sign in to view your bookings.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
        leading:
            Navigator.canPop(context)
                ? Padding(
                  padding: const EdgeInsets.only(left: 16.0),
                  child: Container(
                    decoration: BoxDecoration(
                      color: theme.colorScheme.background,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: Icon(
                        Icons.arrow_back_ios_new,
                        color: theme.colorScheme.onSurface,
                        size: 18,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                )
                : null,
        title: Text(
          'Booking Management',
          style: theme.textTheme.titleLarge?.copyWith(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Container(
            height: 56,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              indicator: BoxDecoration(
                color: theme.colorScheme.primary,
                borderRadius: BorderRadius.circular(24),
              ),
              labelColor: Colors.black,
              labelStyle: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              unselectedLabelColor: theme.colorScheme.onSurface.withOpacity(
                0.6,
              ),
              unselectedLabelStyle: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w500,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              labelPadding: const EdgeInsets.symmetric(horizontal: 4),
              splashBorderRadius: BorderRadius.circular(24),
              tabs:
                  _statusTabs.map((tab) {
                    return Tab(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: theme.colorScheme.onSurface.withOpacity(
                              0.15,
                            ),
                            width: 1,
                          ),
                        ),
                        child: Text(tab),
                      ),
                    );
                  }).toList(),
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children:
            _statusValues
                .map((status) => _buildBookingList(_user, status, theme))
                .toList(),
      ),
      bottomNavigationBar: const PartnerBottomNavBar(currentIndex: 2),
    );
  }

  Widget _buildBookingList(
    User user,
    UnifiedBookingStatus? status,
    ThemeData theme,
  ) {
    // For partners, fetch bookings where hostId == user.uid
    final stream = OrderService.getPartnerBookings(status);

    return StreamBuilder<List<UnifiedBooking>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final bookings = snapshot.data ?? [];
        if (bookings.isEmpty) {
          String statusText = _getStatusText(status);
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.receipt_long_outlined,
                  size: 64,
                  color: theme.colorScheme.onSurface.withOpacity(0.3),
                ),
                const SizedBox(height: 16),
                Text(
                  'No ${statusText.toLowerCase()} bookings',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.6),
                  ),
                ),
              ],
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: bookings.length,
          itemBuilder: (context, index) {
            final booking = bookings[index];

            // Auto-update confirmed bookings to ongoing 30 mins before pickup time
            if (booking.status == UnifiedBookingStatus.confirmed &&
                booking.pickupTime != null &&
                booking.pickupTime!.isNotEmpty) {
              try {
                final now = DateTime.now();
                final pickupDateTime = DateTime.parse(booking.pickupTime!);
                final diff = pickupDateTime.difference(now);
                if (diff.inMinutes <= 30 && diff.inMinutes > 0) {
                  // Only update if still confirmed
                  OrderService.startRide(booking.id);
                }
              } catch (e) {
                // Ignore parse errors
              }
            }

            return Card(
              margin: const EdgeInsets.only(bottom: 16),
              child: InkWell(
                onTap:
                    booking.status == UnifiedBookingStatus.confirmed ||
                            booking.status == UnifiedBookingStatus.ongoing
                        ? () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder:
                                  (context) => BookingRequestDetailsScreen(
                                    bookingId: booking.id,
                                  ),
                            ),
                          );
                        }
                        : null,
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  leading:
                      booking.carImageUrl.isNotEmpty
                          ? ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              booking.carImageUrl,
                              width: 60,
                              height: 60,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  width: 60,
                                  height: 60,
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.surfaceVariant,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    Icons.directions_car,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                );
                              },
                            ),
                          )
                          : Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceVariant,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.directions_car,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                  title: Text(
                    '${booking.carBrand} ${booking.carModel}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'From: ${_formatDate(booking.startDate)}',
                        style: theme.textTheme.bodyMedium,
                      ),
                      Text(
                        'To: ${_formatDate(booking.endDate)}',
                        style: theme.textTheme.bodyMedium,
                      ),
                      Text(
                        'Total: ₦${booking.totalAmount.toStringAsFixed(2)}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _buildPaymentStatusChip(
                            booking.status,
                            context,
                            theme,
                          ),
                          // Show End Ride button beside status chip if ongoing
                          if (booking.status == UnifiedBookingStatus.ongoing)
                            Padding(
                              padding: const EdgeInsets.only(left: 12.0),
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: theme.colorScheme.primary,
                                  foregroundColor: theme.colorScheme.onPrimary,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                  textStyle: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  minimumSize: Size(0, 0),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                onPressed: () async {
                                  final confirm = await showDialog<bool>(
                                    context: context,
                                    builder:
                                        (context) => AlertDialog(
                                          title: const Text('End Ride?'),
                                          content: const Text(
                                            'Are you sure you want to end this ride? This action cannot be undone.',
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed:
                                                  () => Navigator.of(
                                                    context,
                                                  ).pop(false),
                                              child: const Text('Cancel'),
                                            ),
                                            TextButton(
                                              style: TextButton.styleFrom(
                                                foregroundColor:
                                                    theme.colorScheme.error,
                                              ),
                                              onPressed:
                                                  () => Navigator.of(
                                                    context,
                                                  ).pop(true),
                                              child: const Text('End Ride'),
                                            ),
                                          ],
                                        ),
                                  );
                                  if (confirm == true) {
                                    await OrderService.completeRide(booking.id);
                                    // Move to Completed tab
                                    _tabController.animateTo(
                                      _statusTabs.indexOf('Completed'),
                                    );
                                  }
                                },
                                child: const Text('End Ride'),
                              ),
                            ),
                        ],
                      ),
                      // Show Accept/Reject buttons if booking is pending
                      ...(booking.status == UnifiedBookingStatus.pending
                          ? [
                            Padding(
                              padding: const EdgeInsets.only(top: 12.0),
                              child: Row(
                                children: [
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor:
                                          theme.colorScheme.primary,
                                      foregroundColor:
                                          theme.colorScheme.onPrimary,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 8,
                                      ),
                                      textStyle: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      minimumSize: Size(0, 0),
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    onPressed: () async {
                                      await OrderService.updateBookingStatus(
                                        booking.id,
                                        UnifiedBookingStatus.awaitingPayment,
                                        'accept',
                                      );
                                      // Move to Awaiting Payment tab
                                      _tabController.animateTo(
                                        _statusTabs.indexOf('Awaiting Payment'),
                                      );
                                    },
                                    child: const Text('Accept'),
                                  ),
                                  const SizedBox(width: 12),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: theme.colorScheme.error,
                                      foregroundColor:
                                          theme.colorScheme.onError,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 8,
                                      ),
                                      textStyle: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      minimumSize: Size(0, 0),
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    onPressed: () async {
                                      await OrderService.updateBookingStatus(
                                        booking.id,
                                        UnifiedBookingStatus.rejected,
                                        'reject',
                                      );
                                      // Move to Rejected tab
                                      _tabController.animateTo(
                                        _statusTabs.indexOf('Rejected'),
                                      );
                                    },
                                    child: const Text('Reject'),
                                  ),
                                ],
                              ),
                            ),
                          ]
                          : []),
                    ],
                  ),
                  trailing:
                      booking.assignedDriverId != null &&
                              booking.assignedDriverId!.isNotEmpty
                          ? _buildAssignedDriverAvatar(
                            booking.assignedDriverId!,
                            theme,
                          )
                          : null,
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildAssignedDriverAvatar(String driverId, ThemeData theme) {
    return FutureBuilder<DocumentSnapshot>(
      future:
          FirebaseFirestore.instance.collection('drivers').doc(driverId).get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const SizedBox.shrink();
        }

        final driverData = snapshot.data!.data() as Map<String, dynamic>;
        final profileUrl = driverData['profilePictureUrl'] as String?;
        final name = driverData['fullName'] as String? ?? 'Driver';

        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: theme.colorScheme.surfaceVariant,
              backgroundImage:
                  profileUrl != null && profileUrl.isNotEmpty
                      ? NetworkImage(profileUrl)
                      : null,
              child:
                  profileUrl == null || profileUrl.isEmpty
                      ? Icon(
                        Icons.person,
                        size: 20,
                        color: theme.colorScheme.onSurfaceVariant,
                      )
                      : null,
            ),
            const SizedBox(height: 4),
            Text(
              name.split(' ').first,
              style: theme.textTheme.labelSmall?.copyWith(fontSize: 10),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        );
      },
    );
  }

  Widget _buildPaymentStatusChip(
    UnifiedBookingStatus status,
    BuildContext context,
    ThemeData theme,
  ) {
    Color color;
    String label;
    switch (status) {
      case UnifiedBookingStatus.pending:
        color = Colors.orange;
        label = 'Pending';
        break;
      case UnifiedBookingStatus.confirmed:
        color = Colors.blue;
        label = 'Confirmed';
        break;
      case UnifiedBookingStatus.awaitingPayment:
        color = Colors.purple;
        label = 'Awaiting Payment';
        break;
      case UnifiedBookingStatus.ongoing:
        color = Colors.green;
        label = 'Ongoing';
        break;
      case UnifiedBookingStatus.completed:
        color = Colors.grey;
        label = 'Completed';
        break;
      case UnifiedBookingStatus.cancelled:
        color = Colors.red;
        label = 'Cancelled';
        break;
      case UnifiedBookingStatus.rejected:
        color = Colors.red;
        label = 'Rejected';
        break;
      case UnifiedBookingStatus.expired:
        color = Colors.grey;
        label = 'Expired';
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return DateFormat('MMM d, y').format(date);
  }

  String _getStatusText(UnifiedBookingStatus? status) {
    if (status == null) {
      return 'bookings';
    }
    switch (status) {
      case UnifiedBookingStatus.pending:
        return 'Pending';
      case UnifiedBookingStatus.confirmed:
        return 'Confirmed';
      case UnifiedBookingStatus.awaitingPayment:
        return 'Awaiting Payment';
      case UnifiedBookingStatus.ongoing:
        return 'Ongoing';
      case UnifiedBookingStatus.completed:
        return 'Completed';
      case UnifiedBookingStatus.cancelled:
        return 'Cancelled';
      case UnifiedBookingStatus.rejected:
        return 'Rejected';
      case UnifiedBookingStatus.expired:
        return 'Expired';
    }
  }
}
