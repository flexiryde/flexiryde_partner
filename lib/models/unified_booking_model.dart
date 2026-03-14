import 'package:cloud_firestore/cloud_firestore.dart';

// Unified status enum for both apps
enum UnifiedBookingStatus {
  pending, // New booking request
  confirmed, // Partner approved, waiting for payment
  awaitingPayment, // Customer needs to pay
  ongoing, // Payment made, ride in progress
  completed, // Ride finished
  cancelled, // Customer cancelled
  rejected, // Partner rejected
  expired, // Booking expired
}

// Unified booking type enum
enum UnifiedBookingType { dropOff, fullDay, custom }

/// Claim model for insurance claims on a booking.
class Claim {
  /// Unique claim ID
  final String claimId;

  /// Booking ID this claim is for
  final String bookingId;

  /// User ID who submitted the claim
  final String userId;

  /// Type of claim (e.g. damage, accident)
  final String type;

  /// Description of the claim
  final String description;

  /// List of photo URLs for evidence
  final List<String> photos;

  /// Status of the claim (e.g. submitted, approved, rejected)
  final String status;

  /// Payout amount (if any)
  final double? payoutAmount;

  /// When the claim was created
  final DateTime createdAt;

  /// When the claim was last updated
  final DateTime? updatedAt;

  /// AI triage result (if any)
  final String? aiTriageResult;

  Claim({
    required this.claimId,
    required this.bookingId,
    required this.userId,
    required this.type,
    required this.description,
    required this.photos,
    required this.status,
    this.payoutAmount,
    required this.createdAt,
    this.updatedAt,
    this.aiTriageResult,
  });

  factory Claim.fromMap(Map<String, dynamic> data) {
    return Claim(
      claimId: data['claimId'] ?? '',
      bookingId: data['bookingId'] ?? '',
      userId: data['userId'] ?? '',
      type: data['type'] ?? '',
      description: data['description'] ?? '',
      photos: List<String>.from(data['photos'] ?? []),
      status: data['status'] ?? 'submitted',
      payoutAmount: data['payoutAmount']?.toDouble(),
      createdAt:
          data['createdAt'] is Timestamp
              ? (data['createdAt'] as Timestamp).toDate()
              : DateTime.now(),
      updatedAt:
          data['updatedAt'] is Timestamp
              ? (data['updatedAt'] as Timestamp).toDate()
              : null,
      aiTriageResult: data['aiTriageResult'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'claimId': claimId,
      'bookingId': bookingId,
      'userId': userId,
      'type': type,
      'description': description,
      'photos': photos,
      'status': status,
      'payoutAmount': payoutAmount,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      'aiTriageResult': aiTriageResult,
    };
  }
}

/// Unified Booking model for both customer and partner apps.
/// This model is kept in sync with the customer app (see lib/models/unified_booking_model.dart).
class UnifiedBooking {
  /// Unique booking ID (Firestore doc ID)
  final String id;

  /// Customer's user ID
  final String customerId;

  /// Partner/host's user ID
  final String hostId;

  /// Car document ID
  final String carId;

  /// Car information (structured)
  final Map<String, dynamic> carData;

  /// Customer's name
  final String customerName;

  /// Customer's phone number
  final String customerPhone;

  /// Customer's email
  final String customerEmail;

  /// Booking start date
  final DateTime startDate;

  /// Booking end date
  final DateTime endDate;

  /// Optional pickup time
  final String? pickupTime;

  /// Customer's 4-digit PIN to start the ride
  final String? pinCode;

  /// ID of the driver assigned to this booking
  final String? assignedDriverId;

  /// Booking type (dropOff, fullDay, custom)
  final UnifiedBookingType bookingType;

  /// Pickup location (address)
  final String? pickupLocation;

  /// Dropoff location (address)
  final String? dropoffLocation;

  /// Special instructions for the ride
  final String? specialInstructions;

  /// Base price (before extras)
  final double subTotal;

  /// Total price of extra services
  final double extrasTotal;

  /// Total amount (subTotal + extras)
  final double totalAmount;

  /// Price for security escort (if selected)
  final double? securityPrice;

  /// Price for bodyguard (if selected)
  final double? bodyguardPrice;

  /// List of extra services (maps)
  final List<Map<String, dynamic>> extraServices;

  /// Booking status (pending, confirmed, etc)
  final UnifiedBookingStatus status;

  /// Booking creation timestamp
  final DateTime createdAt;

  /// Last update timestamp
  final DateTime? updatedAt;

  /// Whether the booking is paid
  final bool isPaid;

  /// Payment method (e.g. Paystack)
  final String? paymentMethod;

  /// Payment transaction ID
  final String? transactionId;

  /// Payment details (map)
  final Map<String, dynamic>? paymentDetails;

  /// Reason for rejection (if rejected)
  final String? rejectionReason;

  // --- Insurance & Claims fields ---
  /// Whether insurance was selected for this booking
  final bool insuranceSelected;

  /// Type of insurance (if any)
  final String? insuranceType;

  /// Insurance premium amount
  final double? insurancePremium;

  /// Insurance policy ID
  final String? insurancePolicyId;

  /// Insurance status (e.g. active, expired)
  final String? insuranceStatus;

  /// List of claims (if any) for this booking
  final List<Claim> claims;

  /// When the ride actually started (for timing/ending ride)
  final DateTime? rideStartedAt;

  UnifiedBooking({
    required this.id,
    required this.customerId,
    required this.hostId,
    required this.carId,
    required this.carData,
    required this.customerName,
    required this.customerPhone,
    required this.customerEmail,
    required this.startDate,
    required this.endDate,
    this.pickupTime,
    this.pinCode,
    this.assignedDriverId,
    required this.bookingType,
    this.pickupLocation,
    this.dropoffLocation,
    this.specialInstructions,
    required this.subTotal,
    required this.extrasTotal,
    required this.totalAmount,
    this.securityPrice,
    this.bodyguardPrice,
    required this.extraServices,
    required this.status,
    required this.createdAt,
    this.updatedAt,
    required this.isPaid,
    this.paymentMethod,
    this.transactionId,
    this.paymentDetails,
    this.rejectionReason,
    this.insuranceSelected = false,
    this.insuranceType,
    this.insurancePremium,
    this.insurancePolicyId,
    this.insuranceStatus,
    this.claims = const [],
    this.rideStartedAt,
  });

  /// Factory constructor from Firestore document
  factory UnifiedBooking.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UnifiedBooking(
      id: doc.id,
      customerId: data['customerId'] ?? '',
      hostId: data['hostId'] ?? '',
      carId: data['carId'] ?? '',
      carData: data['carData'] as Map<String, dynamic>? ?? {},
      customerName: data['customerName'] ?? '',
      customerPhone: data['customerPhone'] ?? '',
      customerEmail: data['customerEmail'] ?? '',
      startDate:
          data['startDate'] is Timestamp
              ? (data['startDate'] as Timestamp).toDate()
              : DateTime.now(),
      endDate:
          data['endDate'] is Timestamp
              ? (data['endDate'] as Timestamp).toDate()
              : DateTime.now(),
      pickupTime: data['pickupTime']?.toString(),
      pinCode:
          data['pinCode']?.toString() ??
          data['tripPin']
              ?.toString(), // Ensure string, map from tripPin if pinCode is null
      assignedDriverId: data['assignedDriverId']?.toString(),
      bookingType: UnifiedBookingType.values.firstWhere(
        (e) => e.toString() == 'UnifiedBookingType.${data['bookingType']}',
        orElse: () => UnifiedBookingType.fullDay,
      ),
      pickupLocation: data['pickupLocation'],
      dropoffLocation: data['dropoffLocation'],
      specialInstructions: data['specialInstructions'],
      subTotal: (data['subTotal'] ?? 0.0).toDouble(),
      extrasTotal: (data['extrasTotal'] ?? 0.0).toDouble(),
      totalAmount: (data['totalAmount'] ?? 0.0).toDouble(),
      securityPrice: data['securityPrice']?.toDouble(),
      bodyguardPrice: data['bodyguardPrice']?.toDouble(),
      extraServices: List<Map<String, dynamic>>.from(
        data['extraServices'] ?? [],
      ),
      status: UnifiedBookingStatus.values.firstWhere(
        (e) => e.toString() == 'UnifiedBookingStatus.${data['status']}',
        orElse: () => UnifiedBookingStatus.pending,
      ),
      createdAt:
          data['createdAt'] is Timestamp
              ? (data['createdAt'] as Timestamp).toDate()
              : DateTime.now(),
      updatedAt:
          data['updatedAt'] is Timestamp
              ? (data['updatedAt'] as Timestamp).toDate()
              : null,
      isPaid: data['isPaid'] ?? false,
      paymentMethod: data['paymentMethod'],
      transactionId: data['transactionId'],
      paymentDetails:
          data['paymentDetails'] != null
              ? Map<String, dynamic>.from(data['paymentDetails'])
              : null,
      rejectionReason: data['rejectionReason'],
      insuranceSelected: data['insuranceSelected'] ?? false,
      insuranceType: data['insuranceType'],
      insurancePremium: data['insurancePremium']?.toDouble(),
      insurancePolicyId: data['insurancePolicyId'],
      insuranceStatus: data['insuranceStatus'],
      claims:
          data['claims'] != null
              ? List<Map<String, dynamic>>.from(
                data['claims'],
              ).map((c) => Claim.fromMap(c)).toList()
              : [],
      rideStartedAt:
          data['rideStartedAt'] is Timestamp
              ? (data['rideStartedAt'] as Timestamp).toDate()
              : null,
    );
  }

  /// Convert to Firestore map
  Map<String, dynamic> toFirestore() {
    return {
      'customerId': customerId,
      'hostId': hostId,
      'carId': carId,
      'carData': carData,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'customerEmail': customerEmail,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'pickupTime': pickupTime,
      'pinCode': pinCode,
      'assignedDriverId': assignedDriverId,
      'bookingType': bookingType.toString().split('.').last,
      'pickupLocation': pickupLocation,
      'dropoffLocation': dropoffLocation,
      'specialInstructions': specialInstructions,
      'subTotal': subTotal,
      'extrasTotal': extrasTotal,
      'totalAmount': totalAmount,
      'securityPrice': securityPrice,
      'bodyguardPrice': bodyguardPrice,
      'extraServices': extraServices,
      'status': status.toString().split('.').last,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      'isPaid': isPaid,
      'paymentMethod': paymentMethod,
      'transactionId': transactionId,
      'paymentDetails': paymentDetails,
      'rejectionReason': rejectionReason,
      'insuranceSelected': insuranceSelected,
      'insuranceType': insuranceType,
      'insurancePremium': insurancePremium,
      'insurancePolicyId': insurancePolicyId,
      'insuranceStatus': insuranceStatus,
      'claims': claims.map((c) => c.toMap()).toList(),
      'rideStartedAt':
          rideStartedAt != null ? Timestamp.fromDate(rideStartedAt!) : null,
    };
  }

  // Helper methods
  bool get isActive =>
      status == UnifiedBookingStatus.confirmed ||
      status == UnifiedBookingStatus.awaitingPayment ||
      status == UnifiedBookingStatus.ongoing;
  bool get isCompleted => status == UnifiedBookingStatus.completed;
  bool get isCancelled =>
      status == UnifiedBookingStatus.cancelled ||
      status == UnifiedBookingStatus.rejected;
  bool get isPending => status == UnifiedBookingStatus.pending;

  int get durationInDays {
    return endDate.difference(startDate).inDays + 1;
  }

  String get statusDisplayName {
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

  String get bookingTypeDisplayName {
    switch (bookingType) {
      case UnifiedBookingType.dropOff:
        return 'Drop-off';
      case UnifiedBookingType.fullDay:
        return 'Full Day';
      case UnifiedBookingType.custom:
        return 'Custom';
    }
  }

  // Convenience getters for car data
  String get carModel => carData['model'] ?? '';
  String get carBrand => carData['brand'] ?? '';
  String get carImageUrl => carData['coverImageUrl'] ?? '';
  String get carYear => carData['year']?.toString() ?? '';

  bool get canEndRide {
    if (rideStartedAt == null) return false;
    return DateTime.now().isAfter(rideStartedAt!.add(const Duration(hours: 1)));
  }
}
