// ignore_for_file: avoid_types_as_parameter_names

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/unified_booking_model.dart';
import 'booking_migration_service.dart';
import 'notification_service.dart';

class OrderService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  // Create a new booking using unified model
  static Future<String> createBooking({
    required String carId,
    required Map<String, dynamic> carData,
    required String customerName,
    required String customerPhone,
    required String customerEmail,
    required DateTime startDate,
    required DateTime endDate,
    required UnifiedBookingType bookingType,
    required double subTotal,
    required double extrasTotal,
    required double totalAmount,
    double? securityPrice,
    double? bodyguardPrice,
    String? pickupLocation,
    String? dropoffLocation,
    String? pickupTime,
    String? pinCode,
    String? specialInstructions,
    required List<Map<String, dynamic>> extraServices,
  }) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('User not authenticated');
      }

      // Get car details to get hostId
      final carDoc = await _firestore.collection('cars').doc(carId).get();
      if (!carDoc.exists) {
        throw Exception('Car not found');
      }

      final carDataFromDb = carDoc.data() as Map<String, dynamic>;
      final hostId = carDataFromDb['hostId'];

      // Create unified booking
      final booking = UnifiedBooking(
        id: '', // Will be set by Firestore
        customerId: currentUser.uid,
        hostId: hostId,
        carId: carId,
        carData: carData,
        customerName: customerName,
        customerPhone: customerPhone,
        customerEmail: customerEmail,
        startDate: startDate,
        endDate: endDate,
        pickupTime: pickupTime,
        pinCode: pinCode,
        bookingType: bookingType,
        pickupLocation: pickupLocation,
        dropoffLocation: dropoffLocation,
        specialInstructions: specialInstructions,
        subTotal: subTotal,
        extrasTotal: extrasTotal,
        totalAmount: totalAmount,
        securityPrice: securityPrice,
        bodyguardPrice: bodyguardPrice,
        extraServices: extraServices,
        status: UnifiedBookingStatus.pending,
        createdAt: DateTime.now(),
        isPaid: false,
      );

      // Add booking to Firestore using migration service
      final bookingId = await BookingMigrationService.createUnifiedBooking(
        booking,
      );
      return bookingId;
    } catch (e) {
      throw Exception('Failed to create booking: $e');
    }
  }

  // Get bookings for a partner using unified model
  static Stream<List<UnifiedBooking>> getPartnerBookings(
    UnifiedBookingStatus? status,
  ) {
    final partnerId = _auth.currentUser?.uid;
    if (partnerId == null) return Stream.value([]);

    return BookingMigrationService.getPartnerBookings(partnerId, status);
  }

  // Get bookings for a customer using unified model
  static Stream<List<UnifiedBooking>> getCustomerBookings(
    UnifiedBookingStatus? status,
  ) {
    final customerId = _auth.currentUser?.uid;
    if (customerId == null) return Stream.value([]);

    return BookingMigrationService.getCustomerBookings(customerId, status);
  }

  // Get a specific booking using unified model
  static Future<UnifiedBooking?> getBooking(String bookingId) async {
    try {
      final doc = await _firestore.collection('bookings').doc(bookingId).get();
      if (doc.exists) {
        return UnifiedBooking.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get booking: $e');
    }
  }

  // Update booking status (for partners) using unified model
  static Future<void> updateBookingStatus(
    String bookingId,
    UnifiedBookingStatus newStatus,
    String action, {
    String? rejectionReason,
  }) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('User not authenticated');
      }

      // Verify the user is the host of this booking
      final booking = await getBooking(bookingId);
      if (booking == null) {
        throw Exception('Booking not found');
      }

      if (booking.hostId != currentUser.uid) {
        throw Exception('Unauthorized to update this booking');
      }

      await BookingMigrationService.updateBookingStatus(
        bookingId,
        newStatus,
        rejectionReason: rejectionReason,
      );
    } catch (e) {
      throw Exception('Failed to update booking status: $e');
    }
  }

  // Cancel booking (for customers) using unified model
  static Future<void> cancelBooking(String bookingId) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('User not authenticated');
      }

      // Verify the user is the customer of this booking
      final booking = await getBooking(bookingId);
      if (booking == null) {
        throw Exception('Booking not found');
      }

      if (booking.customerId != currentUser.uid) {
        throw Exception('Unauthorized to cancel this booking');
      }

      // Only allow cancellation if booking is pending or confirmed
      if (booking.status != UnifiedBookingStatus.pending &&
          booking.status != UnifiedBookingStatus.confirmed) {
        throw Exception('Cannot cancel booking in current status');
      }

      await BookingMigrationService.updateBookingStatus(
        bookingId,
        UnifiedBookingStatus.cancelled,
      );
    } catch (e) {
      throw Exception('Failed to cancel booking: $e');
    }
  }

  // Mark booking as paid using unified model
  static Future<void> markBookingAsPaid(
    String bookingId,
    String paymentMethod,
    String transactionId,
  ) async {
    try {
      await BookingMigrationService.updateBookingStatus(
        bookingId,
        UnifiedBookingStatus.awaitingPayment,
        paymentMethod: paymentMethod,
        transactionId: transactionId,
      );
    } catch (e) {
      throw Exception('Failed to mark booking as paid: $e');
    }
  }

  // Start ride (transition from confirmed to ongoing)
  static Future<void> startRide(String bookingId) async {
    try {
      await BookingMigrationService.updateBookingStatus(
        bookingId,
        UnifiedBookingStatus.ongoing,
      );
      // Send notifications and emails
      final booking = await getBooking(bookingId);
      if (booking != null) {
        // Push notification to partner
        await NotificationService.sendRideStatusNotification(
          userId: booking.hostId,
          orderId: bookingId,
          status: 'started',
          message:
              'The ride for ${booking.carBrand} ${booking.carModel} has started.',
        );
        // Push notification to customer
        await NotificationService.sendRideStatusNotification(
          userId: booking.customerId,
          orderId: bookingId,
          status: 'started',
          message: 'Your ride has started. Enjoy your journey!',
        );
        // Trigger email to customer
        await _triggerBookingStatusEmail(
          booking: booking,
          status: 'ongoing',
          recipientEmail: booking.customerEmail,
          recipientName: booking.customerName,
        );
        // Trigger email to partner
        final partnerDoc =
            await _firestore.collection('users').doc(booking.hostId).get();
        if (partnerDoc.exists) {
          final partnerData = partnerDoc.data();
          final partnerEmail = partnerData?['email'] as String? ?? '';
          final partnerName =
              partnerData?['companyName'] as String? ??
              '${partnerData?['firstName'] ?? ''} ${partnerData?['lastName'] ?? ''}'
                  .trim();
          if (partnerEmail.isNotEmpty) {
            await _triggerBookingStatusEmail(
              booking: booking,
              status: 'ongoing',
              recipientEmail: partnerEmail,
              recipientName: partnerName.isEmpty ? 'Partner' : partnerName,
            );
          }
        }
      }
    } catch (e) {
      throw Exception('Failed to start ride: $e');
    }
  }

  // Complete ride
  static Future<void> completeRide(String bookingId) async {
    try {
      await BookingMigrationService.updateBookingStatus(
        bookingId,
        UnifiedBookingStatus.completed,
      );
      // Send notifications and emails
      final booking = await getBooking(bookingId);
      if (booking != null) {
        // Push notification to partner
        await NotificationService.sendRideStatusNotification(
          userId: booking.hostId,
          orderId: bookingId,
          status: 'ended',
          message:
              'The ride for ${booking.carBrand} ${booking.carModel} has been completed.',
        );
        // Push notification to customer
        await NotificationService.sendRideStatusNotification(
          userId: booking.customerId,
          orderId: bookingId,
          status: 'ended',
          message:
              'Your ride has been completed. Thank you for choosing FlexiRyde!',
        );
        // Trigger email to customer
        await _triggerBookingStatusEmail(
          booking: booking,
          status: 'completed',
          recipientEmail: booking.customerEmail,
          recipientName: booking.customerName,
        );
        // Trigger email to partner
        final partnerDoc =
            await _firestore.collection('users').doc(booking.hostId).get();
        if (partnerDoc.exists) {
          final partnerData = partnerDoc.data();
          final partnerEmail = partnerData?['email'] as String? ?? '';
          final partnerName =
              partnerData?['companyName'] as String? ??
              '${partnerData?['firstName'] ?? ''} ${partnerData?['lastName'] ?? ''}'
                  .trim();
          if (partnerEmail.isNotEmpty) {
            await _triggerBookingStatusEmail(
              booking: booking,
              status: 'completed',
              recipientEmail: partnerEmail,
              recipientName: partnerName.isEmpty ? 'Partner' : partnerName,
            );
          }
        }
      }
    } catch (e) {
      throw Exception('Failed to complete ride: $e');
    }
  }

  /// Helper: write a doc to `booking_status_emails` to trigger the Cloud Function
  static Future<void> _triggerBookingStatusEmail({
    required UnifiedBooking booking,
    required String status,
    required String recipientEmail,
    required String recipientName,
  }) async {
    if (recipientEmail.isEmpty) return;
    try {
      await _firestore.collection('booking_status_emails').add({
        'email': recipientEmail,
        'recipientName': recipientName,
        'status': status,
        'bookingId': booking.id,
        'carBrand': booking.carBrand,
        'carModel': booking.carModel,
        'pickupLocation': booking.pickupLocation ?? '',
        'dropoffLocation': booking.dropoffLocation ?? '',
        'startDate': booking.startDate.toIso8601String(),
        'endDate': booking.endDate.toIso8601String(),
        'totalAmount': booking.totalAmount,
        'createdAt': FieldValue.serverTimestamp(),
        'emailSent': false,
      });
    } catch (e) {
      // Don't throw — email is non-critical
      print('Failed to trigger booking status email: $e');
    }
  }

  // Get booking statistics for partner using unified model
  static Future<Map<String, dynamic>> getPartnerBookingStats() async {
    try {
      final partnerId = _auth.currentUser?.uid;
      if (partnerId == null) {
        throw Exception('User not authenticated');
      }

      final bookingsSnapshot =
          await _firestore
              .collection('bookings')
              .where('hostId', isEqualTo: partnerId)
              .get();

      final bookings =
          bookingsSnapshot.docs
              .map((doc) => UnifiedBooking.fromFirestore(doc))
              .toList();

      int totalBookings = bookings.length;
      int pendingBookings =
          bookings
              .where(
                (booking) => booking.status == UnifiedBookingStatus.pending,
              )
              .length;
      int activeBookings = bookings.where((booking) => booking.isActive).length;
      int completedBookings =
          bookings.where((booking) => booking.isCompleted).length;
      int cancelledBookings =
          bookings.where((booking) => booking.isCancelled).length;
      double totalEarnings = bookings
          .where((booking) => booking.isCompleted && booking.isPaid)
          .fold(0.0, (sum, booking) => sum + booking.totalAmount);

      return {
        'totalBookings': totalBookings,
        'pendingBookings': pendingBookings,
        'activeBookings': activeBookings,
        'completedBookings': completedBookings,
        'cancelledBookings': cancelledBookings,
        'totalEarnings': totalEarnings,
      };
    } catch (e) {
      throw Exception('Failed to get booking statistics: $e');
    }
  }

  // Check if car is available for booking using unified model
  static Future<bool> isCarAvailable(
    String carId,
    DateTime startDate,
    DateTime endDate,
  ) async {
    try {
      // Check if car exists and is available
      final carDoc = await _firestore.collection('cars').doc(carId).get();
      if (!carDoc.exists) return false;

      final carData = carDoc.data() as Map<String, dynamic>;
      if (carData['isAvailable'] != true) return false;

      // Check for conflicting bookings
      final conflictingBookings =
          await _firestore
              .collection('bookings')
              .where('carId', isEqualTo: carId)
              .where(
                'status',
                whereIn: [
                  UnifiedBookingStatus.pending.toString().split('.').last,
                  UnifiedBookingStatus.confirmed.toString().split('.').last,
                  UnifiedBookingStatus.awaitingPayment
                      .toString()
                      .split('.')
                      .last,
                  UnifiedBookingStatus.ongoing.toString().split('.').last,
                ],
              )
              .get();

      for (final doc in conflictingBookings.docs) {
        final booking = UnifiedBooking.fromFirestore(doc);

        // Check for date overlap
        if (startDate.isBefore(booking.endDate) &&
            endDate.isAfter(booking.startDate)) {
          return false; // Conflict found
        }
      }

      return true;
    } catch (e) {
      throw Exception('Failed to check car availability: $e');
    }
  }

  // Migrate existing bookings to unified format
  static Future<void> migrateExistingBookings() async {
    try {
      await BookingMigrationService.migrateAllBookings();
    } catch (e) {
      throw Exception('Failed to migrate bookings: $e');
    }
  }

  /// Submit a new claim (global collection + booking claims array)
  static Future<void> submitClaim({
    required Claim claim,
    required String bookingId,
    required String customerId,
    required String partnerId,
  }) async {
    final batch = _firestore.batch();
    final claimRef = _firestore.collection('claims').doc(claim.claimId);
    final bookingRef = _firestore.collection('bookings').doc(bookingId);

    // Save claim to global collection
    batch.set(claimRef, claim.toMap());
    // Add claim to booking's claims array
    batch.update(bookingRef, {
      'claims': FieldValue.arrayUnion([claim.toMap()]),
    });
    await batch.commit();

    // Notify partner and customer
    await NotificationService.sendNotification(
      partnerId,
      'New Claim Filed',
      'A claim has been filed for one of your rides.',
      'claim_filed',
      orderId: bookingId,
      additionalData: {'claimId': claim.claimId},
    );
    await NotificationService.sendNotification(
      customerId,
      'Claim Submitted',
      'Your claim has been submitted and is under review.',
      'claim_submitted',
      orderId: bookingId,
      additionalData: {'claimId': claim.claimId},
    );
    // Optionally notify admin (if you have an admin userId or topic)
  }

  /// Get all claims for the current partner (hostId == current user)
  static Stream<List<Claim>> getPartnerClaims() {
    final partnerId = _auth.currentUser?.uid;
    if (partnerId == null) return const Stream.empty();
    return _firestore
        .collection('claims')
        .where('partnerId', isEqualTo: partnerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Claim.fromMap(doc.data())).toList(),
        );
  }

  /// Get all claims for a specific booking
  static Stream<List<Claim>> getClaimsForBooking(String bookingId) {
    return _firestore
        .collection('claims')
        .where('bookingId', isEqualTo: bookingId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Claim.fromMap(doc.data())).toList(),
        );
  }

  /// Update claim status (for admin or AI triage)
  static Future<void> updateClaimStatus({
    required String claimId,
    required String status,
    String? aiTriageResult,
    double? payoutAmount,
  }) async {
    final claimRef = _firestore.collection('claims').doc(claimId);
    await claimRef.update({
      'status': status,
      if (aiTriageResult != null) 'aiTriageResult': aiTriageResult,
      if (payoutAmount != null) 'payoutAmount': payoutAmount,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    // Optionally notify users about status change
  }

  /// Get all claims for the current customer (userId == current user)
  static Stream<List<Claim>> getCustomerClaims() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return const Stream.empty();
    return _firestore
        .collection('claims')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Claim.fromMap(doc.data())).toList(),
        );
  }

  /// Get all claims (admin view)
  static Stream<List<Claim>> getAllClaims() {
    return _firestore
        .collection('claims')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Claim.fromMap(doc.data())).toList(),
        );
  }
}
