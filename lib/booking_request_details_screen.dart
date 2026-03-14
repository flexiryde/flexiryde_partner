import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';
import 'theme/app_theme.dart';
import 'models/driver.dart';
import 'services/driver_service.dart';

class BookingRequestDetailsScreen extends StatefulWidget {
  final String bookingId;
  const BookingRequestDetailsScreen({super.key, required this.bookingId});

  @override
  State<BookingRequestDetailsScreen> createState() =>
      _BookingRequestDetailsScreenState();
}

class _BookingRequestDetailsScreenState
    extends State<BookingRequestDetailsScreen> {
  // Helper to parse Firestore Timestamp or String to DateTime
  DateTime? _parseFirestoreDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  bool _isLoading = false;
  Map<String, dynamic>? bookingData;
  StreamSubscription<DocumentSnapshot>? _bookingListener;
  final String? _partnerId = FirebaseAuth.instance.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    _setupRealTimeListener();
  }

  void _setupRealTimeListener() {
    _bookingListener = FirebaseFirestore.instance
        .collection('bookings')
        .doc(widget.bookingId)
        .snapshots()
        .listen(
          (snapshot) {
            if (snapshot.exists) {
              setState(() => bookingData = snapshot.data());
            } else {
              setState(() => bookingData = null);
            }
          },
          onError: (error) {
            debugPrint('Error listening to booking: $error');
            setState(() => bookingData = null);
          },
        );
  }

  @override
  void dispose() {
    _bookingListener?.cancel();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    return "${date.day}/${date.month}/${date.year}";
  }

  String _formatTime(DateTime date) {
    return "${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}";
  }

  // Status update functions
  Future<void> _updateBookingStatus(
    String newStatus, {
    String? rejectionReason,
  }) async {
    if (_partnerId == null) return;

    setState(() => _isLoading = true);
    try {
      final updateData = {
        'status': newStatus,
        'updatedAt': FieldValue.serverTimestamp(),
        'lastAction': newStatus,
        'lastActionBy': _partnerId,
        'lastActionAt': FieldValue.serverTimestamp(),
      };

      if (rejectionReason != null) {
        updateData['rejectionReason'] = rejectionReason;
      }

      await FirebaseFirestore.instance
          .collection('bookings')
          .doc(widget.bookingId)
          .update(updateData);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Status updated to ${newStatus.toUpperCase()}',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onPrimary,
              ),
            ),
            backgroundColor: Theme.of(context).colorScheme.primary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to update status: $e',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onError,
              ),
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _handleAcceptBooking() async {
    await _updateBookingStatus('awaitingPayment');
  }

  Future<void> _handleRejectBooking() async {
    final TextEditingController reasonController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: Theme.of(context).cardColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                Icon(Icons.cancel, color: Theme.of(context).colorScheme.error),
                const SizedBox(width: 8),
                Text(
                  'Reject Booking',
                  style: TextStyle(
                    color: Theme.of(context).textTheme.bodyLarge?.color,
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Are you sure you want to reject this booking?',
                  style: TextStyle(
                    color: Theme.of(context).textTheme.bodySmall?.color,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: reasonController,
                  decoration: InputDecoration(
                    labelText: 'Reason for rejection (optional)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    fillColor: Theme.of(context).colorScheme.surface,
                    filled: true,
                  ),
                  style: TextStyle(
                    color: Theme.of(context).textTheme.bodyLarge?.color,
                  ),
                  maxLines: 3,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(
                  'Cancel',
                  style: TextStyle(
                    color: Theme.of(context).textTheme.bodySmall?.color,
                  ),
                ),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.error,
                ),
                child: Text('Reject'),
              ),
            ],
          ),
    );

    if (confirmed == true) {
      await _updateBookingStatus(
        'rejected',
        rejectionReason: reasonController.text.trim(),
      );
    }
  }

  Future<void> _handleStartRide() async {
    await _updateBookingStatus('ongoing');
  }

  // Get action button for current status
  Widget? _getActionButton() {
    final currentStatus = bookingData?['status'] ?? '';

    switch (currentStatus) {
      case 'pending':
        return Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _handleAcceptBooking,
                icon: Icon(
                  Icons.check,
                  color: Theme.of(context).colorScheme.primary,
                ),
                label: Text('Accept'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _handleRejectBooking,
                icon: Icon(
                  Icons.close,
                  color: Theme.of(context).colorScheme.primary,
                ),
                label: Text('Reject'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.error,
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        );
      case 'awaitingPayment':
        return null;
      case 'confirmed':
        final assignedDriverId = bookingData?['assignedDriverId'];
        if (assignedDriverId == null || assignedDriverId.toString().isEmpty) {
          return ElevatedButton.icon(
            onPressed:
                _isLoading ? null : () => _showAssignDriverSheet(context),
            icon: Icon(Icons.person_add, color: AppColors.darkBackground),
            label: Text('Assign Driver'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: AppColors.darkBackground,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          );
        }
        return Container(
          padding: EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.success.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.success),
          ),
          child: Center(
            child: Text(
              'Driver Assigned',
              style: TextStyle(
                color: AppColors.success,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        );
      case 'paid':
        return ElevatedButton.icon(
          onPressed: _isLoading ? null : _handleStartRide,
          icon: Icon(
            Icons.play_arrow,
            color: Theme.of(context).colorScheme.primary,
          ),
          label: Text('Start Ride'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: AppColors.primary,
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      case 'ongoing':
        // --- REMOVE End Ride Button: Do not show any button in ongoing status ---
        return null;
      default:
        return null;
    }
  }

  void _showAssignDriverSheet(BuildContext context) {
    if (_partnerId == null) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.darkBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          expand: false,
          builder: (context, scrollController) {
            return Column(
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.darkTextTertiary.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Assign Driver',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.darkTextPrimary,
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.close,
                          color: AppColors.darkTextSecondary,
                        ),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: StreamBuilder<List<Driver>>(
                    stream: DriverService.getDriversForPartner(_partnerId!),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (snapshot.hasError) {
                        return Center(
                          child: Text(
                            'Error loading drivers: ${snapshot.error}',
                            style: TextStyle(color: AppColors.error),
                          ),
                        );
                      }

                      final drivers =
                          (snapshot.data ?? [])
                              .where((d) => d.isActive)
                              .toList();

                      if (drivers.isEmpty) {
                        return Center(
                          child: Text(
                            'No active drivers available.\nGo to Driver Management to add one.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.darkTextSecondary,
                            ),
                          ),
                        );
                      }

                      return ListView.builder(
                        controller: scrollController,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: drivers.length,
                        itemBuilder: (context, index) {
                          final driver = drivers[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            color: AppColors.darkCard,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(
                                color: AppColors.darkTextTertiary.withOpacity(
                                  0.2,
                                ),
                              ),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              leading: CircleAvatar(
                                backgroundColor: AppColors.darkSurface,
                                backgroundImage:
                                    driver.profilePictureUrl != null &&
                                            driver.profilePictureUrl!.isNotEmpty
                                        ? NetworkImage(
                                          driver.profilePictureUrl!,
                                        )
                                        : null,
                                child:
                                    driver.profilePictureUrl == null ||
                                            driver.profilePictureUrl!.isEmpty
                                        ? Icon(
                                          Icons.person,
                                          color: AppColors.darkTextSecondary,
                                        )
                                        : null,
                              ),
                              title: Text(
                                driver.fullName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(driver.phoneNumber),
                              trailing: SizedBox(
                                width: 100,
                                height: 36,
                                child: ElevatedButton(
                                  onPressed: () {
                                    Navigator.pop(context); // Close sheet
                                    _assignDriverToBooking(driver.id);
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: AppColors.darkCard,
                                    padding: EdgeInsets.zero,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  child: const Text('Assign'),
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _assignDriverToBooking(String driverId) async {
    setState(() => _isLoading = true);
    try {
      await FirebaseFirestore.instance
          .collection('bookings')
          .doc(widget.bookingId)
          .update({
            'assignedDriverId': driverId,
            'updatedAt': FieldValue.serverTimestamp(),
          });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Driver assigned successfully'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to assign driver: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildDetailRow(String label, String value, BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.darkTextTertiary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.darkTextPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Loading state
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppColors.darkBackground,
        appBar: AppBar(
          title: Text(
            'Order Details',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: AppColors.darkTextPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: AppColors.darkBackground,
          iconTheme: IconThemeData(color: AppColors.darkTextPrimary),
          elevation: 0,
        ),
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    // Booking not found
    if (bookingData == null) {
      return Scaffold(
        backgroundColor: AppColors.darkBackground,
        appBar: AppBar(
          title: Text(
            'Order Details',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: AppColors.darkTextPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: AppColors.darkBackground,
          iconTheme: IconThemeData(color: AppColors.darkTextPrimary),
          elevation: 0,
        ),
        body: Center(
          child: Text(
            'Fetching Order...',
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(color: AppColors.darkTextSecondary),
          ),
        ),
      );
    }

    // Booking found, show details
    final status = bookingData!['status'] ?? '';
    String carModel = '';
    if (bookingData!['carModel'] != null &&
        bookingData!['carModel'].toString().isNotEmpty) {
      carModel = bookingData!['carModel'];
    } else if (bookingData!['carData'] != null &&
        bookingData!['carData']['model'] != null) {
      carModel = bookingData!['carData']['model'];
    } else {
      carModel = 'Car Model';
    }

    String carImageUrl = '';
    final carData = bookingData!['carData'];
    if (carData != null) {
      if (carData['coverImageUrl'] != null &&
          carData['coverImageUrl'].toString().isNotEmpty) {
        carImageUrl = carData['coverImageUrl'];
      } else if (carData['imageUrls'] != null &&
          carData['imageUrls'] is List &&
          (carData['imageUrls'] as List).isNotEmpty) {
        carImageUrl = carData['imageUrls'][0];
      }
    }
    if (carImageUrl.isEmpty &&
        bookingData!['carImageUrl'] != null &&
        bookingData!['carImageUrl'].toString().isNotEmpty) {
      carImageUrl = bookingData!['carImageUrl'];
    }
    final totalAmount = (bookingData!['totalAmount'] ?? 0).toDouble();
    final startDate = _parseFirestoreDate(bookingData!['startDate']);
    final rawPickupTime = bookingData!['pickupTime'];
    final pickupTime = _parseFirestoreDate(rawPickupTime);
    final endDate = _parseFirestoreDate(bookingData!['endDate']);
    final customerName = bookingData!['customerName'] ?? 'Customer';
    final carBrand = bookingData!['carBrand'] ?? '';
    final pickupLocation = bookingData!['pickupLocation'] ?? '';
    final dropoffLocation = bookingData!['dropoffLocation'] ?? '';
    final rideOption = bookingData!['rideOption'] ?? '';
    final driverOption = bookingData!['driverOption'] ?? 'With Driver';
    final selfDriveCautionFee =
        (bookingData!['selfDriveCautionFee'] ?? 0).toDouble();
    final extraServices = (bookingData!['extraServices'] as List?) ?? [];
    final customerPhone = bookingData!['customerPhone'] ?? '';
    final customerEmail = bookingData!['customerEmail'] ?? '';
    final paymentStatus = bookingData!['paymentStatus'] ?? '';
    final rejectionReason = bookingData!['rejectionReason'];

    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        title: Text(
          'Order Details',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: AppColors.darkTextPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: AppColors.darkBackground,
        iconTheme: IconThemeData(color: AppColors.darkTextPrimary),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- Car & Customer Card ---
            Container(
              decoration: BoxDecoration(
                color: AppColors.darkCard,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.08),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child:
                        carImageUrl.isNotEmpty
                            ? Image.network(
                              carImageUrl,
                              width: 100,
                              height: 80,
                              fit: BoxFit.cover,
                              errorBuilder:
                                  (c, e, s) => Container(
                                    width: 100,
                                    height: 80,
                                    color: AppColors.darkSurface,
                                    child: Icon(
                                      Icons.image_not_supported,
                                      color: AppColors.darkTextTertiary,
                                    ),
                                  ),
                            )
                            : Container(
                              width: 100,
                              height: 80,
                              color: AppColors.darkSurface,
                              child: Icon(
                                Icons.directions_car,
                                color: AppColors.darkTextTertiary,
                                size: 40,
                              ),
                            ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          carModel,
                          style: Theme.of(
                            context,
                          ).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.darkTextPrimary,
                          ),
                        ),
                        if (carBrand.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              carBrand,
                              style: Theme.of(
                                context,
                              ).textTheme.bodyMedium?.copyWith(
                                color: AppColors.darkTextSecondary,
                              ),
                            ),
                          ),
                        const SizedBox(height: 10),
                        Text(
                          'Customer: $customerName',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: AppColors.darkTextSecondary),
                        ),
                        if (customerPhone.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              'Phone: $customerPhone',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: AppColors.darkTextTertiary),
                            ),
                          ),
                        if (customerEmail.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              'Email: $customerEmail',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: AppColors.darkTextTertiary),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            // --- Booking Info Card ---
            Container(
              decoration: BoxDecoration(
                color: AppColors.darkCard,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.08),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Booking Information',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.darkTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _buildDetailRow('Booking ID', widget.bookingId, context),
                  if (startDate != null)
                    _buildDetailRow(
                      'Start Date',
                      '${_formatDate(startDate)} at ${_formatTime(startDate)}',
                      context,
                    ),
                  if (pickupTime != null)
                    _buildDetailRow(
                      'Pickup Time',
                      '${_formatDate(pickupTime)} at ${_formatTime(pickupTime)}',
                      context,
                    )
                  else if (rawPickupTime != null &&
                      rawPickupTime.toString().trim().isNotEmpty)
                    _buildDetailRow(
                      'Pickup Time',
                      rawPickupTime.toString(),
                      context,
                    ),
                  if (endDate != null)
                    _buildDetailRow(
                      'End Date',
                      '${_formatDate(endDate)} at ${_formatTime(endDate)}',
                      context,
                    ),
                  if (pickupLocation.isNotEmpty)
                    _buildDetailRow('Pickup Location', pickupLocation, context),
                  if (dropoffLocation.isNotEmpty)
                    _buildDetailRow(
                      'Dropoff Location',
                      dropoffLocation,
                      context,
                    ),
                  if (rideOption.isNotEmpty)
                    _buildDetailRow('Ride Option', rideOption, context),
                  _buildDetailRow('Driver Option', driverOption, context),
                  if (selfDriveCautionFee > 0)
                    _buildDetailRow(
                      'Caution Fee',
                      '₦${selfDriveCautionFee.toStringAsFixed(0)}',
                      context,
                    ),
                  _buildDetailRow(
                    'Total Amount',
                    '₦${totalAmount.toStringAsFixed(0)}',
                    context,
                  ),
                  if (paymentStatus.isNotEmpty)
                    _buildDetailRow('Payment Status', paymentStatus, context),
                  if (extraServices.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Extra Services',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.darkTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ...extraServices.map<Widget>((service) {
                      final name = service['name'] ?? '';
                      final price = service['price'] ?? 0;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            Icon(
                              Icons.check,
                              color: AppColors.primary,
                              size: 16,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                name,
                                style: Theme.of(
                                  context,
                                ).textTheme.bodyMedium?.copyWith(
                                  color: AppColors.darkTextSecondary,
                                ),
                              ),
                            ),
                            Text(
                              '₦${price.toString()}',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: AppColors.darkTextPrimary),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                  if (status == 'rejected' && rejectionReason != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.error.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.error.withOpacity(0.18),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.error_outline,
                              color: AppColors.error,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Rejection Reason: $rejectionReason',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: AppColors.error),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  if (_getActionButton() != null) ...[
                    const SizedBox(height: 24),
                    _getActionButton()!,
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
