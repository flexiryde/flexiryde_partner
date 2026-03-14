import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/unified_booking_model.dart';

class BookingMigrationService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Migrate existing customer app booking to unified format
  /// Handles insurance and claims fields for future compatibility.
  static Map<String, dynamic> migrateCustomerBooking(
    Map<String, dynamic> customerBooking,
  ) {
    return {
      'customerId': customerBooking['userId'] ?? '',
      'hostId': customerBooking['hostId'] ?? '',
      'carId': customerBooking['carId'] ?? '',
      'carData': {
        'model': customerBooking['carModel'] ?? '',
        'brand': customerBooking['carBrand'] ?? '',
        'coverImageUrl': customerBooking['carImageUrl'] ?? '',
        'year': customerBooking['carYear'] ?? '',
      },
      'customerName': customerBooking['customerName'] ?? '',
      'customerPhone': customerBooking['customerPhone'] ?? '',
      'customerEmail': customerBooking['customerEmail'] ?? '',
      'startDate': customerBooking['startDate'],
      'endDate': customerBooking['endDate'],
      'pickupTime': customerBooking['pickupTime'],
      'pinCode': customerBooking['pinCode']?.toString(),
      'bookingType': _mapCustomerRideOptionToUnified(
        customerBooking['rideOption'],
      ),
      'pickupLocation': customerBooking['pickupLocation'] ?? '',
      'dropoffLocation': customerBooking['dropoffLocation'] ?? '',
      'specialInstructions': customerBooking['specialInstructions'],
      'subTotal': customerBooking['subTotal'] ?? 0.0,
      'extrasTotal': customerBooking['extrasTotal'] ?? 0.0,
      'totalAmount': customerBooking['totalAmount'] ?? 0.0,
      'securityPrice': customerBooking['securityPrice'],
      'bodyguardPrice': customerBooking['bodyguardPrice'],
      'extraServices': customerBooking['extraServices'] ?? [],
      'status': _mapCustomerStatusToUnified(customerBooking['status']),
      'createdAt': customerBooking['createdAt'],
      'updatedAt': customerBooking['updatedAt'],
      'isPaid': customerBooking['isPaid'] ?? false,
      'paymentMethod': customerBooking['paymentMethod'],
      'transactionId': customerBooking['transactionId'],
      'paymentDetails': customerBooking['paymentDetails'],
      'rejectionReason': customerBooking['rejectionReason'],
      // Insurance & claims fields (default or migrate if present)
      'insuranceSelected': customerBooking['insuranceSelected'] ?? false,
      'insuranceType': customerBooking['insuranceType'],
      'insurancePremium': customerBooking['insurancePremium'],
      'insurancePolicyId': customerBooking['insurancePolicyId'],
      'insuranceStatus': customerBooking['insuranceStatus'],
      'claims': customerBooking['claims'] ?? [],
      'rideStartedAt': customerBooking['rideStartedAt'],
    };
  }

  /// Migrate existing partner app order to unified format
  /// Handles insurance and claims fields for future compatibility.
  static Map<String, dynamic> migratePartnerOrder(
    Map<String, dynamic> partnerOrder,
  ) {
    return {
      'customerId': partnerOrder['customerId'] ?? '',
      'hostId': partnerOrder['hostId'] ?? '',
      'carId': partnerOrder['carId'] ?? '',
      'carData': partnerOrder['carData'] ?? {},
      'customerName': partnerOrder['customerName'] ?? '',
      'customerPhone': partnerOrder['customerPhone'] ?? '',
      'customerEmail': partnerOrder['customerEmail'] ?? '',
      'startDate': partnerOrder['startDate'],
      'endDate': partnerOrder['endDate'],
      'pickupTime': partnerOrder['pickupTime'],
      'pinCode': partnerOrder['pinCode']?.toString(),
      'bookingType': _mapPartnerOrderTypeToUnified(partnerOrder['orderType']),
      'pickupLocation': partnerOrder['pickupLocation'],
      'dropoffLocation': partnerOrder['dropoffLocation'],
      'specialInstructions': partnerOrder['specialInstructions'],
      'subTotal':
          partnerOrder['subTotal'] ?? partnerOrder['totalAmount'] ?? 0.0,
      'extrasTotal': partnerOrder['extrasTotal'] ?? 0.0,
      'totalAmount': partnerOrder['totalAmount'] ?? 0.0,
      'securityPrice': partnerOrder['securityPrice'],
      'bodyguardPrice': partnerOrder['bodyguardPrice'],
      'extraServices': partnerOrder['extraServices'] ?? [],
      'status': _mapPartnerStatusToUnified(partnerOrder['status']),
      'createdAt': partnerOrder['createdAt'],
      'updatedAt': partnerOrder['updatedAt'],
      'isPaid': partnerOrder['isPaid'] ?? false,
      'paymentMethod': partnerOrder['paymentMethod'],
      'transactionId': partnerOrder['transactionId'],
      'paymentDetails': partnerOrder['paymentDetails'],
      'rejectionReason': partnerOrder['rejectionReason'],
      // Insurance & claims fields (default or migrate if present)
      'insuranceSelected': partnerOrder['insuranceSelected'] ?? false,
      'insuranceType': partnerOrder['insuranceType'],
      'insurancePremium': partnerOrder['insurancePremium'],
      'insurancePolicyId': partnerOrder['insurancePolicyId'],
      'insuranceStatus': partnerOrder['insuranceStatus'],
      'claims': partnerOrder['claims'] ?? [],
      'rideStartedAt': partnerOrder['rideStartedAt'],
    };
  }

  /// Convert customer app ride option to unified booking type
  static String _mapCustomerRideOptionToUnified(String? rideOption) {
    switch (rideOption?.toLowerCase()) {
      case 'dropoff':
      case 'drop-off':
        return 'dropOff';
      case 'fullday':
      case 'full day':
        return 'fullDay';
      case 'custom':
        return 'custom';
      default:
        return 'fullDay';
    }
  }

  /// Convert partner app order type to unified booking type
  static String _mapPartnerOrderTypeToUnified(String? orderType) {
    switch (orderType?.toLowerCase()) {
      case 'dropoff':
      case 'drop-off':
        return 'dropOff';
      case 'fullday':
      case 'full day':
        return 'fullDay';
      case 'custom':
        return 'custom';
      default:
        return 'fullDay';
    }
  }

  /// Convert customer app status to unified status
  static String _mapCustomerStatusToUnified(String? status) {
    switch (status?.toLowerCase()) {
      case 'pending':
        return 'pending';
      case 'awaitingpayment':
      case 'awaiting_payment':
        return 'awaitingPayment';
      case 'confirmed':
        return 'confirmed';
      case 'ongoing':
        return 'ongoing';
      case 'completed':
        return 'completed';
      case 'cancelled':
      case 'canceled':
        return 'cancelled';
      case 'rejected':
        return 'rejected';
      case 'expired':
        return 'expired';
      default:
        return 'pending';
    }
  }

  /// Convert partner app status to unified status
  static String _mapPartnerStatusToUnified(String? status) {
    switch (status?.toLowerCase()) {
      case 'pending':
        return 'pending';
      case 'confirmed':
        return 'confirmed';
      case 'ongoing':
        return 'ongoing';
      case 'completed':
        return 'completed';
      case 'cancelled':
      case 'canceled':
        return 'cancelled';
      case 'rejected':
        return 'rejected';
      default:
        return 'pending';
    }
  }

  /// Batch migrate all existing bookings in Firestore
  static Future<void> migrateAllBookings() async {
    try {
      final batch = _firestore.batch();
      final bookingsSnapshot = await _firestore.collection('bookings').get();

      for (final doc in bookingsSnapshot.docs) {
        final data = doc.data();

        // Check if this is already in unified format
        if (data.containsKey('bookingType') && data.containsKey('subTotal')) {
          continue; // Already migrated
        }

        // Determine if this is customer or partner format and migrate accordingly
        Map<String, dynamic> migratedData;
        if (data.containsKey('userId')) {
          // Customer app format
          migratedData = migrateCustomerBooking(data);
        } else if (data.containsKey('customerId')) {
          // Partner app format
          migratedData = migratePartnerOrder(data);
        } else {
          // Unknown format, skip
          continue;
        }

        // Update the document with migrated data
        batch.update(doc.reference, migratedData);
      }

      await batch.commit();
      print('Successfully migrated ${bookingsSnapshot.docs.length} bookings');
    } catch (e) {
      print('Error migrating bookings: $e');
      rethrow;
    }
  }

  /// Create a new booking in unified format
  static Future<String> createUnifiedBooking(UnifiedBooking booking) async {
    try {
      final docRef = await _firestore
          .collection('bookings')
          .add(booking.toFirestore());
      return docRef.id;
    } catch (e) {
      print('Error creating unified booking: $e');
      rethrow;
    }
  }

  /// Get unified bookings for a customer
  static Stream<List<UnifiedBooking>> getCustomerBookings(
    String customerId,
    UnifiedBookingStatus? status,
  ) {
    Query query = _firestore
        .collection('bookings')
        .where('customerId', isEqualTo: customerId)
        .orderBy('createdAt', descending: true);

    if (status != null) {
      query = query.where(
        'status',
        isEqualTo: status.toString().split('.').last,
      );
    }

    return query.snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => UnifiedBooking.fromFirestore(doc))
          .toList();
    });
  }

  /// Get unified bookings for a partner
  static Stream<List<UnifiedBooking>> getPartnerBookings(
    String hostId,
    UnifiedBookingStatus? status,
  ) {
    Query query = _firestore
        .collection('bookings')
        .where('hostId', isEqualTo: hostId)
        .orderBy('createdAt', descending: true);

    if (status != null) {
      query = query.where(
        'status',
        isEqualTo: status.toString().split('.').last,
      );
    }

    return query.snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => UnifiedBooking.fromFirestore(doc))
          .toList();
    });
  }

  /// Update booking status
  static Future<void> updateBookingStatus(
    String bookingId,
    UnifiedBookingStatus newStatus, {
    String? rejectionReason,
    String? paymentMethod,
    String? transactionId,
  }) async {
    try {
      final updateData = <String, dynamic>{
        'status': newStatus.toString().split('.').last,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (rejectionReason != null) {
        updateData['rejectionReason'] = rejectionReason;
      }

      if (paymentMethod != null) {
        updateData['paymentMethod'] = paymentMethod;
      }

      if (transactionId != null) {
        updateData['transactionId'] = transactionId;
      }

      if (newStatus == UnifiedBookingStatus.awaitingPayment ||
          newStatus == UnifiedBookingStatus.ongoing) {
        updateData['isPaid'] = true;
      }

      // Set rideStartedAt when status is set to ongoing
      if (newStatus == UnifiedBookingStatus.ongoing) {
        updateData['rideStartedAt'] = FieldValue.serverTimestamp();
      }
      // Clear rideStartedAt when completed
      if (newStatus == UnifiedBookingStatus.completed) {
        updateData['rideStartedAt'] = FieldValue.delete();
      }

      await _firestore.collection('bookings').doc(bookingId).update(updateData);
    } catch (e) {
      print('Error updating booking status: $e');
      rethrow;
    }
  }
}
