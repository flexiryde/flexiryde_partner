import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'theme/app_theme.dart';
import 'dart:async';
import 'booking_request_details_screen.dart';
import 'home_screen.dart';
import 'partner_chat_screen.dart';
import 'partner_profile_screen.dart';

// ===================== PartnerBookingRequestsScreen =====================
class PartnerBookingRequestsScreen extends StatefulWidget {
  const PartnerBookingRequestsScreen({super.key});

  @override
  State<PartnerBookingRequestsScreen> createState() => _PartnerBookingRequestsScreenState();
}

class _PartnerBookingRequestsScreenState extends State<PartnerBookingRequestsScreen> with SingleTickerProviderStateMixin {
  String? _partnerId;
  late TabController _tabController;
  final List<Tab> _tabs = const [
    Tab(text: 'Accept'),
    Tab(text: 'Payment'),
    Tab(text: 'Ongoing'),
    Tab(text: 'Completed'),
    Tab(text: 'Rejected'),
  ];

  final int _currentIndex = 2;

  @override
  void initState() {
    super.initState();
    _partnerId = FirebaseAuth.instance.currentUser?.uid;
    _tabController = TabController(length: _tabs.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _onBottomNavTapped(int index) {
    if (index == _currentIndex) return;
    Widget page;
    switch (index) {
      case 0:
        page = const HomeScreen();
        break;
      case 1:
        page = const PartnerChatScreen();
        break;
      case 2:
        page = const PartnerBookingRequestsScreen();
        break;
      case 3:
        page = const PartnerProfileScreen();
        break;
      default:
        return;
    }
    Navigator.pushAndRemoveUntil(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => page,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text(
          'Booking Requests',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
        ),
        centerTitle: true,
        backgroundColor: AppTheme.backgroundColor,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          tabs: _tabs,
          labelColor: AppTheme.accentColor,
          unselectedLabelColor: AppTheme.textTertiary,
          indicatorColor: AppTheme.accentColor,
        ),
      ),
      body: _partnerId == null
          ? Center(child: CircularProgressIndicator(color: AppTheme.accentColor))
          : TabBarView(
              controller: _tabController,
              children: [
                _buildBookingList('pending'), // Accept
                _buildBookingList('awaitingPayment'), // Payment
                _buildBookingList('paid'), // Ongoing
                _buildBookingList('completed'), // Completed
                _buildBookingList('rejected'), // Rejected
              ],
            ),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  Widget _buildBookingList(String status) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .where('hostId', isEqualTo: _partnerId)
          .where('status', isEqualTo: status)
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator(color: AppTheme.accentColor));
        }
        if (snapshot.hasError) {
          return Center(child: Text('Failed to load requests', style: TextStyle(color: AppTheme.textPrimary)));
        }
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return _buildEmptyState();
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          separatorBuilder: (context, i) => const SizedBox(height: 16),
          itemBuilder: (context, i) {
            final data = docs[i].data() as Map<String, dynamic>;
            return _buildBookingCard(data, docs[i].id, status);
          },
        );
      },
    );
  }

  Widget _buildBookingCard(Map<String, dynamic> data, String bookingId, String status) {
    final carModel = data['carModel'] ?? 'Car Model';
    final carImageUrl = data['carImageUrl'] ?? '';
    final totalAmount = (data['totalAmount'] ?? 0).toDouble();
    final startDate = (data['startDate'] as Timestamp?)?.toDate();
    final endDate = (data['endDate'] as Timestamp?)?.toDate();
    final rejectionReason = data['rejectionReason'] ?? '';

    Widget card = Container(
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: carImageUrl.isNotEmpty
                  ? Image.network(
                      carImageUrl,
                      width: 80,
                      height: 60,
                      fit: BoxFit.cover,
                      errorBuilder: (c, e, s) => Container(
                        width: 80,
                        height: 60,
                        color: AppTheme.surfaceColor,
                        child: Icon(Icons.image_not_supported, color: AppTheme.textTertiary),
                      ),
                    )
                  : Container(
                      width: 80,
                      height: 60,
                      color: AppTheme.surfaceColor,
                      child: Icon(Icons.directions_car, color: AppTheme.textTertiary),
                    ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    carModel,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (startDate != null && endDate != null)
                    Text(
                      '${_formatDate(startDate)} - ${_formatDate(endDate)}',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                  const SizedBox(height: 6),
                  Text(
                    '₦${totalAmount.toStringAsFixed(0)}',
                    style: TextStyle(
                      color: AppTheme.accentColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  if (status == 'awaitingPayment')
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: _buildPaymentStatusButton(bookingId, data),
                    ),
                  if (status == 'paid')
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: _buildEndRideButton(bookingId),
                    ),
                  if (status == 'rejected' && rejectionReason.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text('Reason: $rejectionReason', style: TextStyle(color: AppTheme.errorColor, fontSize: 13)),
                    ),
                ],
              ),
            ),
          ),
          if (status == 'pending')
            IconButton(
              icon: Icon(Icons.cancel, color: AppTheme.errorColor),
              onPressed: () => _showRejectDialog(bookingId),
              tooltip: 'Reject',
            ),
          if (status == 'pending')
            IconButton(
              icon: Icon(Icons.check_circle, color: AppTheme.successColor),
              onPressed: () => _handleAccept(data, bookingId),
              tooltip: 'Accept',
            ),
          if (status != 'pending' && status != 'awaitingPayment' && status != 'paid')
            Icon(Icons.chevron_right, color: AppTheme.textTertiary),
          const SizedBox(width: 12),
        ],
      ),
    );

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BookingRequestDetailsScreen(bookingId: bookingId),
          ),
        );
      },
      child: card,
    );
  }

  Widget _buildPaymentStatusButton(String bookingId, Map<String, dynamic> data) {
    final isPaid = data['status'] == 'paid';
    return ElevatedButton.icon(
      onPressed: isPaid ? null : () => _handlePaymentReceived(bookingId, data),
      icon: Icon(isPaid ? Icons.check_circle : Icons.payment, color: AppTheme.primaryColor),
      label: Text(isPaid ? 'Payment Received' : 'Pending Payment', style: TextStyle(color: AppTheme.primaryColor)),
      style: ElevatedButton.styleFrom(
        backgroundColor: isPaid ? AppTheme.successColor : AppTheme.infoColor,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _handlePaymentReceived(String bookingId, Map<String, dynamic> data) async {
    // Fetch partner subscription
    final subDoc = await FirebaseFirestore.instance.collection('partner_subscriptions').doc(_partnerId).get();
    final subData = subDoc.data();
    double percent = 0.82; // Default Standard
    if (subData != null && subData['tier'] == 'elitePro') percent = 0.90;
    final double totalAmount = (data['totalAmount'] ?? 0).toDouble();
    final double earning = totalAmount * percent;
    // Add earning to wallet
    await FirebaseFirestore.instance.collection('wallet_transactions').add({
      'partnerId': _partnerId,
      'orderId': bookingId,
      'orderDetails': data['carModel'] ?? '',
      'amount': earning,
      'timestamp': FieldValue.serverTimestamp(),
      'transactionType': 'earning',
      'status': null,
      'transactionId': null,
      'failureReason': null,
    });
    // Update wallet balance
    final walletDoc = await FirebaseFirestore.instance.collection('wallet_balances').doc(_partnerId).get();
    final wallet = walletDoc.data();
    final newBalance = (wallet?['availableBalance'] ?? 0) + earning;
    final newEarnings = (wallet?['totalEarnings'] ?? 0) + earning;
    await FirebaseFirestore.instance.collection('wallet_balances').doc(_partnerId).set({
      'partnerId': _partnerId,
      'availableBalance': newBalance,
      'totalEarnings': newEarnings,
      'totalPayouts': wallet?['totalPayouts'] ?? 0,
      'lastUpdated': FieldValue.serverTimestamp(),
    });
    // Mark booking as paid
    await FirebaseFirestore.instance.collection('bookings').doc(bookingId).update({
      'status': 'paid',
      'updatedAt': FieldValue.serverTimestamp(),
    });
    setState(() {});
  }

  Widget _buildEndRideButton(String bookingId) {
    return ElevatedButton.icon(
      onPressed: () => _showEndRideConfirmation(bookingId),
      icon: Icon(Icons.flag, color: AppTheme.primaryColor),
      label: Text('End Ride', style: TextStyle(color: AppTheme.primaryColor)),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppTheme.successColor,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _showEndRideConfirmation(String bookingId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.flag, color: AppTheme.successColor),
            const SizedBox(width: 8),
            Text('End Ride', style: TextStyle(color: AppTheme.textPrimary)),
          ],
        ),
        content: Text('Are you sure you want to end this ride?', style: TextStyle(color: AppTheme.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: AppTheme.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _handleEndRide(bookingId);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.successColor),
            child: const Text('Yes'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleEndRide(String bookingId) async {
    await FirebaseFirestore.instance.collection('bookings').doc(bookingId).update({
      'status': 'completed',
      'updatedAt': FieldValue.serverTimestamp(),
    });
    setState(() {});
  }

  void _showRejectDialog(String bookingId) {
    final TextEditingController reasonController = TextEditingController();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppTheme.cardColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Reject Booking', style: TextStyle(color: AppTheme.errorColor)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Please provide a reason for rejection:', style: TextStyle(color: AppTheme.textPrimary)),
              const SizedBox(height: 12),
              TextField(
                controller: reasonController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Type reason here...',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  fillColor: AppTheme.surfaceColor,
                  filled: true,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel', style: TextStyle(color: AppTheme.textSecondary)),
            ),
            ElevatedButton(
              onPressed: () async {
                if (reasonController.text.trim().isEmpty) return;
                await FirebaseFirestore.instance.collection('bookings').doc(bookingId).update({
                  'status': 'rejected',
                  'rejectionReason': reasonController.text.trim(),
                  'updatedAt': FieldValue.serverTimestamp(),
                });
                Navigator.pop(context);
                setState(() {});
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.errorColor),
              child: const Text('Submit'),
            ),
          ],
        );
      },
    );
  }

  String _formatDate(DateTime date) {
    return "${date.day}/${date.month}/${date.year}";
  }

  Widget _buildBottomNavigationBar() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onBottomNavTapped,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.transparent,
        elevation: 0,
        selectedItemColor: AppTheme.accentColor,
        unselectedItemColor: AppTheme.textTertiary,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.normal, fontSize: 12),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.chat_outlined),
            activeIcon: Icon(Icons.chat),
            label: 'Chat',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_outlined),
            activeIcon: Icon(Icons.receipt_long),
            label: 'Orders',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Text('No bookings found.', style: TextStyle(color: AppTheme.textSecondary)),
    );
  }

  Future<void> _handleAccept(Map<String, dynamic> booking, String bookingId) async {
    final carId = booking['carId'];
    final startDate = (booking['startDate'] as Timestamp).toDate();
    final endDate = (booking['endDate'] as Timestamp).toDate();
    final conflictQuery = await FirebaseFirestore.instance
        .collection('bookings')
        .where('carId', isEqualTo: carId)
        .where('status', whereIn: ['confirmed', 'awaitingPayment'])
        .where('endDate', isGreaterThanOrEqualTo: startDate)
        .get();
    bool hasConflict = false;
    for (final doc in conflictQuery.docs) {
      final data = doc.data();
      final existingStart = (data['startDate'] as Timestamp).toDate();
      final existingEnd = (data['endDate'] as Timestamp).toDate();
      if (existingStart.isBefore(endDate) && existingEnd.isAfter(startDate.subtract(const Duration(days: 1)))) {
        hasConflict = true;
        break;
      }
    }
    if (hasConflict) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: AppTheme.cardColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(Icons.error, color: AppTheme.errorColor),
              const SizedBox(width: 8),
              Text('Booking Conflict', style: TextStyle(color: AppTheme.textPrimary)),
            ],
          ),
          content: Text(
            'This car is already booked for this period.',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('OK', style: TextStyle(color: AppTheme.accentColor)),
            ),
          ],
        ),
      );
    } else {
      await FirebaseFirestore.instance.collection('bookings').doc(bookingId).update({
        'status': 'awaitingPayment',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      setState(() {});
    }
  }
}