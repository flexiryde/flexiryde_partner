import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../models/unified_booking_model.dart';
import '../signin_screeen.dart';
import '../theme/app_theme.dart';
import '../theme/app_widgets.dart';
import '../widgets/driver_bottom_nav_bar.dart';
import 'driver_booking_detail_screen.dart';

class DriverHomeScreen extends StatefulWidget {
  const DriverHomeScreen({super.key});

  @override
  State<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends State<DriverHomeScreen> {
  final User? _user = FirebaseAuth.instance.currentUser;

  @override
  Widget build(BuildContext context) {
    if (_user == null) {
      return Scaffold(
        backgroundColor: context.backgroundColor,
        body: const Center(
          child: Text('Please sign in to view your dashboard.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: context.backgroundColor,
      appBar: AppBar(
        title: const Text('Driver Dashboard'),
        backgroundColor: context.backgroundColor,
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: AppColors.error),
            onPressed: () => _handleLogout(context),
          ),
        ],
      ),
      body: _buildBookingsList(),
      bottomNavigationBar: const DriverBottomNavBar(currentIndex: 0),
    );
  }

  Widget _buildBookingsList() {
    return StreamBuilder<QuerySnapshot>(
      // Query bookings assigned to this driver
      stream:
          FirebaseFirestore.instance
              .collection('bookings')
              .where('assignedDriverId', isEqualTo: _user!.uid)
              .orderBy('createdAt', descending: true)
              .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Error: ${snapshot.error}',
                  style: const TextStyle(color: AppColors.error),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => setState(() {}),
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data?.docs ?? [];

        // Fetch all bookings assigned to the driver without filtering
        final activeBookings = docs;

        if (activeBookings.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.assignment_turned_in_outlined,
                  size: 64,
                  color: context.textTertiary,
                ),
                const SizedBox(height: 16),
                Text(
                  'No assigned bookings',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: context.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'When you are assigned a ride,\nit will appear here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.textTertiary),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: activeBookings.length,
          itemBuilder: (context, index) {
            final doc = activeBookings[index];
            final booking = UnifiedBooking.fromFirestore(doc);

            return _buildBookingCard(booking);
          },
        );
      },
    );
  }

  Widget _buildBookingCard(UnifiedBooking booking) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      color: context.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.lgAll,
        side: BorderSide(color: context.dividerColor.withOpacity(0.5)),
      ),
      child: InkWell(
        borderRadius: AppRadius.lgAll,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder:
                  (context) => DriverBookingDetailScreen(bookingId: booking.id),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '${booking.carBrand} ${booking.carModel}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  _buildStatusChip(booking.status),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.person, size: 16, color: context.textSecondary),
                  const SizedBox(width: 8),
                  Text(
                    'Customer: ${booking.customerName}',
                    style: TextStyle(color: context.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.calendar_today,
                    size: 16,
                    color: context.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${_formatDate(booking.startDate)} - ${_formatDate(booking.endDate)}',
                    style: TextStyle(color: context.textSecondary),
                  ),
                ],
              ),
              if (booking.pickupLocation?.isNotEmpty == true) ...[
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.location_on,
                      size: 16,
                      color: context.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        booking.pickupLocation ?? '',
                        style: TextStyle(color: context.textSecondary),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusChip(UnifiedBookingStatus status) {
    Color color;
    String label = status.name.toUpperCase();

    switch (status) {
      case UnifiedBookingStatus.pending:
      case UnifiedBookingStatus.awaitingPayment:
        color = AppColors.warning;
        break;
      case UnifiedBookingStatus.confirmed:
        color = AppColors.primary;
        label = 'CONFIRMED';
        break;
      case UnifiedBookingStatus.ongoing:
        color = AppColors.success;
        break;
      case UnifiedBookingStatus.completed:
        color = context.textSecondary;
        break;
      case UnifiedBookingStatus.cancelled:
      case UnifiedBookingStatus.rejected:
      case UnifiedBookingStatus.expired:
        color = AppColors.error;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: AppRadius.fullAll,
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
    return DateFormat('MMM d, h:mm a').format(date);
  }

  Future<void> _handleLogout(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Logout'),
            content: const Text('Are you sure you want to log out?'),
            backgroundColor: context.cardColor,
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(
                  'Cancel',
                  style: TextStyle(color: context.textSecondary),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text(
                  'Logout',
                  style: TextStyle(color: AppColors.error),
                ),
              ),
            ],
          ),
    );

    if (confirm == true) {
      await FirebaseAuth.instance.signOut();
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const SignInScreen()),
          (route) => false,
        );
      }
    }
  }
}
