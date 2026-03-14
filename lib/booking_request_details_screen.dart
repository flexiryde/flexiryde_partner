import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';
// Assuming you have a service to handle orders
import 'package:elites_chauffeur_partner/theme/app_theme.dart'; // Assuming you have a file for your app theme

class BookingRequestDetailsScreen extends StatefulWidget {
  final String bookingId;
  const BookingRequestDetailsScreen({super.key, required this.bookingId});

  @override
  State<BookingRequestDetailsScreen> createState() => _BookingRequestDetailsScreenState();
}

class _BookingRequestDetailsScreenState extends State<BookingRequestDetailsScreen> {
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
        .listen((snapshot) {
      if (snapshot.exists) {
        setState(() => bookingData = snapshot.data());
      } else {
        setState(() => bookingData = null);
      }
    }, onError: (error) {
      print('Error listening to booking: $error');
      setState(() => bookingData = null);
    });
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
  Future<void> _updateBookingStatus(String newStatus, {String? rejectionReason}) async {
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
            content: Text('Status updated to ${newStatus.toUpperCase()}'),
            backgroundColor: AppTheme.successColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update status: $e'),
            backgroundColor: AppTheme.errorColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.cancel, color: AppTheme.errorColor),
            const SizedBox(width: 8),
            Text('Reject Booking', style: TextStyle(color: AppTheme.textPrimary)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Are you sure you want to reject this booking?', 
                 style: TextStyle(color: AppTheme.textSecondary)),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              decoration: InputDecoration(
                labelText: 'Reason for rejection (optional)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                fillColor: AppTheme.surfaceColor,
                filled: true,
              ),
              style: TextStyle(color: AppTheme.textPrimary),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: TextStyle(color: AppTheme.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.errorColor),
            child: const Text('Reject'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _updateBookingStatus('rejected', rejectionReason: reasonController.text.trim());
    }
  }

  Future<void> _handlePaymentReceived() async {
    await _updateBookingStatus('paid');
  }

  Future<void> _handleStartRide() async {
    await _updateBookingStatus('ongoing');
  }

  Future<void> _handleCompleteRide() async {
    await _updateBookingStatus('completed');
  }

  // Get current status for checkbox logic
  String _getCurrentStatus() {
    return bookingData?['status'] ?? '';
  }

  // Check if status is completed based on current booking status
  bool _isStatusCompleted(String statusToCheck) {
    final currentStatus = _getCurrentStatus();
    
    switch (statusToCheck) {
      case 'accepted':
        return currentStatus == 'awaitingPayment' || 
               currentStatus == 'paid' || 
               currentStatus == 'ongoing' || 
               currentStatus == 'completed';
      case 'payment':
        return currentStatus == 'paid' || 
               currentStatus == 'ongoing' || 
               currentStatus == 'completed';
      case 'ongoing':
        return currentStatus == 'ongoing' || 
               currentStatus == 'completed';
      case 'completed':
        return currentStatus == 'completed';
      case 'rejected':
        return currentStatus == 'rejected';
      default:
        return false;
    }
  }

  // Get action button for current status
  Widget? _getActionButton() {
    final currentStatus = _getCurrentStatus();
    
    switch (currentStatus) {
      case 'pending':
        return Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _handleAcceptBooking,
                icon: Icon(Icons.check, color: AppTheme.primaryColor),
                label: Text('Accept', style: TextStyle(color: AppTheme.primaryColor)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.successColor,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _handleRejectBooking,
                icon: Icon(Icons.close, color: AppTheme.primaryColor),
                label: Text('Reject', style: TextStyle(color: AppTheme.primaryColor)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.errorColor,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ],
        );
      case 'awaitingPayment':
        return ElevatedButton.icon(
          onPressed: _isLoading ? null : _handlePaymentReceived,
          icon: Icon(Icons.payment, color: AppTheme.primaryColor),
          label: Text('Mark Payment Received', style: TextStyle(color: AppTheme.primaryColor)),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.infoColor,
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      case 'paid':
        return ElevatedButton.icon(
          onPressed: _isLoading ? null : _handleStartRide,
          icon: Icon(Icons.play_arrow, color: AppTheme.primaryColor),
          label: Text('Start Ride', style: TextStyle(color: AppTheme.primaryColor)),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.accentColor,
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      case 'ongoing':
        return ElevatedButton.icon(
          onPressed: _isLoading ? null : _handleCompleteRide,
          icon: Icon(Icons.flag, color: AppTheme.primaryColor),
          label: Text('Complete Ride', style: TextStyle(color: AppTheme.primaryColor)),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.successColor,
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        appBar: AppBar(
          title: Text('Order Details', style: TextStyle(color: AppTheme.textPrimary)),
          backgroundColor: AppTheme.backgroundColor,
          iconTheme: IconThemeData(color: AppTheme.textPrimary),
        ),
        body: Center(child: CircularProgressIndicator(color: AppTheme.accentColor)),
      );
    }

    if (bookingData == null) {
      return Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        appBar: AppBar(
          title: Text('Order Details', style: TextStyle(color: AppTheme.textPrimary)),
          backgroundColor: AppTheme.backgroundColor,
          iconTheme: IconThemeData(color: AppTheme.textPrimary),
        ),
        body: Center(
          child: Text('Order not found.', style: TextStyle(color: AppTheme.textSecondary)),
        ),
      );
    }

    final status = bookingData!['status'] ?? '';
    final carModel = bookingData!['carModel'] ?? 'Car Model';
    final carImageUrl = bookingData!['carImageUrl'] ?? '';
    final totalAmount = (bookingData!['totalAmount'] ?? 0).toDouble();
    final startDate = (bookingData!['startDate'] as Timestamp?)?.toDate();
    final endDate = (bookingData!['endDate'] as Timestamp?)?.toDate();
    final customerName = bookingData!['customerName'] ?? 'Customer';
    final carBrand = bookingData!['carBrand'] ?? '';
    final pickupLocation = bookingData!['pickupLocation'] ?? '';
    final dropoffLocation = bookingData!['dropoffLocation'] ?? '';
    final rideOption = bookingData!['rideOption'] ?? '';
    final extraServices = (bookingData!['extraServices'] as List?) ?? [];
    final customerPhone = bookingData!['customerPhone'] ?? '';
    final customerEmail = bookingData!['customerEmail'] ?? '';
    final paymentStatus = bookingData!['paymentStatus'] ?? '';
    final rejectionReason = bookingData!['rejectionReason'];

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text('Order Details', style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.bold)),
        backgroundColor: AppTheme.backgroundColor,
        iconTheme: IconThemeData(color: AppTheme.textPrimary),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- Car & Customer Card ---
            Container(
              decoration: AppTheme.cardDecoration,
              padding: const EdgeInsets.all(20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: carImageUrl.isNotEmpty
                        ? Image.network(
                            carImageUrl,
                            width: 100,
                            height: 80,
                            fit: BoxFit.cover,
                            errorBuilder: (c, e, s) => Container(
                              width: 100,
                              height: 80,
                              color: AppTheme.surfaceColor,
                              child: Icon(Icons.image_not_supported, color: AppTheme.textTertiary),
                            ),
                          )
                        : Container(
                            width: 100,
                            height: 80,
                            color: AppTheme.surfaceColor,
                            child: Icon(Icons.directions_car, color: AppTheme.textTertiary, size: 40),
                          ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(carModel, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
                        if (carBrand.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(carBrand, style: TextStyle(fontSize: 15, color: AppTheme.textSecondary)),
                          ),
                        const SizedBox(height: 10),
                        Text('Customer: $customerName', style: TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
                        if (customerPhone.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text('Phone: $customerPhone', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                          ),
                        if (customerEmail.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text('Email: $customerEmail', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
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
              decoration: AppTheme.cardDecoration,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Booking Information', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
                  const SizedBox(height: 14),
                  _buildDetailRow('Booking ID', widget.bookingId),
                  if (startDate != null)
                    _buildDetailRow('Start Date', '${_formatDate(startDate)} at ${_formatTime(startDate)}'),
                  if (endDate != null)
                    _buildDetailRow('End Date', '${_formatDate(endDate)} at ${_formatTime(endDate)}'),
                  if (pickupLocation.isNotEmpty)
                    _buildDetailRow('Pickup Location', pickupLocation),
                  if (dropoffLocation.isNotEmpty)
                    _buildDetailRow('Dropoff Location', dropoffLocation),
                  if (rideOption.isNotEmpty)
                    _buildDetailRow('Ride Option', rideOption),
                  _buildDetailRow('Total Amount', '₦${totalAmount.toStringAsFixed(0)}'),
                  if (paymentStatus.isNotEmpty)
                    _buildDetailRow('Payment Status', paymentStatus),
                  if (extraServices.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text('Extra Services', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textPrimary, fontSize: 15)),
                    const SizedBox(height: 6),
                    ...extraServices.map<Widget>((service) {
                      final name = service['name'] ?? '';
                      final price = service['price'] ?? 0;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            Icon(Icons.check, color: AppTheme.accentColor, size: 16),
                            const SizedBox(width: 8),
                            Expanded(child: Text(name, style: TextStyle(color: AppTheme.textSecondary))),
                            Text('₦${price.toString()}', style: TextStyle(color: AppTheme.textPrimary)),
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
                          color: AppTheme.errorColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppTheme.errorColor.withOpacity(0.3)),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.error_outline, color: AppTheme.errorColor, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Rejection Reason: $rejectionReason',
                                style: TextStyle(color: AppTheme.errorColor, fontSize: 14),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // --- Status Card ---
            Container(
              decoration: AppTheme.cardDecoration,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Order Status', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
                  const SizedBox(height: 14),
                  _buildStatusCheckbox('Accepted or Rejected', _isStatusCompleted('accepted') || _isStatusCompleted('rejected')),
                  _buildStatusCheckbox('Awaiting Payment from Customer', _isStatusCompleted('payment')),
                  _buildStatusCheckbox('Payment Confirmed', _isStatusCompleted('payment')),
                  _buildStatusCheckbox('Ongoing', _isStatusCompleted('ongoing')),
                  _buildStatusCheckbox('Completed', _isStatusCompleted('completed')),
                  
                  // Action Button
                  if (_getActionButton() != null) ...[
                    const SizedBox(height: 20),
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

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCheckbox(String title, bool isCompleted) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isCompleted ? AppTheme.accentColor : Colors.transparent,
              border: Border.all(
                color: isCompleted ? AppTheme.accentColor : AppTheme.textTertiary,
                width: 2,
              ),
            ),
            child: isCompleted
                ? Icon(
                    Icons.check,
                    color: AppTheme.primaryColor,
                    size: 16,
                  )
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: isCompleted ? AppTheme.textPrimary : AppTheme.textSecondary,
                fontSize: 16,
                fontWeight: isCompleted ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}