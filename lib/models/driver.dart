import 'package:cloud_firestore/cloud_firestore.dart';

enum DriverStatus { pending, verified, rejected, suspended }

class Driver {
  final String id;
  final String partnerId;
  final String fullName;
  final String phoneNumber;
  final String email;
  final String? profilePictureUrl;
  final String? driverLicenseUrl;
  final String? driverLicenseNumber;
  final DateTime? driverLicenseExpiry;
  final DriverStatus status;
  final DateTime createdAt;
  final DateTime? verifiedAt;
  final String? verifiedBy;
  final String? rejectionReason;
  final Map<String, dynamic>? additionalInfo;
  final bool isActive;

  const Driver({
    required this.id,
    required this.partnerId,
    required this.fullName,
    required this.phoneNumber,
    required this.email,
    this.profilePictureUrl,
    this.driverLicenseUrl,
    this.driverLicenseNumber,
    this.driverLicenseExpiry,
    required this.status,
    required this.createdAt,
    this.verifiedAt,
    this.verifiedBy,
    this.rejectionReason,
    this.additionalInfo,
    this.isActive = true,
  });

  factory Driver.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Driver(
      id: doc.id,
      partnerId: data['partnerId'] ?? '',
      fullName: data['fullName'] ?? '',
      phoneNumber: data['phoneNumber'] ?? '',
      email: data['email'] ?? '',
      profilePictureUrl: data['profilePictureUrl'],
      driverLicenseUrl: data['driverLicenseUrl'],
      driverLicenseNumber: data['driverLicenseNumber'],
      driverLicenseExpiry:
          (data['driverLicenseExpiry'] as Timestamp?)?.toDate(),
      status: DriverStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => DriverStatus.pending,
      ),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      verifiedAt: (data['verifiedAt'] as Timestamp?)?.toDate(),
      verifiedBy: data['verifiedBy'],
      rejectionReason: data['rejectionReason'],
      additionalInfo: data['additionalInfo'],
      isActive: data['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'partnerId': partnerId,
      'fullName': fullName,
      'phoneNumber': phoneNumber,
      'email': email,
      'profilePictureUrl': profilePictureUrl,
      'driverLicenseUrl': driverLicenseUrl,
      'driverLicenseNumber': driverLicenseNumber,
      'driverLicenseExpiry':
          driverLicenseExpiry != null
              ? Timestamp.fromDate(driverLicenseExpiry!)
              : null,
      'status': status.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'verifiedAt': verifiedAt != null ? Timestamp.fromDate(verifiedAt!) : null,
      'verifiedBy': verifiedBy,
      'rejectionReason': rejectionReason,
      'additionalInfo': additionalInfo,
      'isActive': isActive,
    };
  }

  Driver copyWith({
    String? id,
    String? partnerId,
    String? fullName,
    String? phoneNumber,
    String? email,
    String? profilePictureUrl,
    String? driverLicenseUrl,
    String? driverLicenseNumber,
    DateTime? driverLicenseExpiry,
    DriverStatus? status,
    DateTime? createdAt,
    DateTime? verifiedAt,
    String? verifiedBy,
    String? rejectionReason,
    Map<String, dynamic>? additionalInfo,
    bool? isActive,
  }) {
    return Driver(
      id: id ?? this.id,
      partnerId: partnerId ?? this.partnerId,
      fullName: fullName ?? this.fullName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      profilePictureUrl: profilePictureUrl ?? this.profilePictureUrl,
      driverLicenseUrl: driverLicenseUrl ?? this.driverLicenseUrl,
      driverLicenseNumber: driverLicenseNumber ?? this.driverLicenseNumber,
      driverLicenseExpiry: driverLicenseExpiry ?? this.driverLicenseExpiry,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      verifiedBy: verifiedBy ?? this.verifiedBy,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      additionalInfo: additionalInfo ?? this.additionalInfo,
      isActive: isActive ?? this.isActive,
    );
  }

  String get statusDisplayName {
    switch (status) {
      case DriverStatus.pending:
        return 'Pending Verification';
      case DriverStatus.verified:
        return 'Verified';
      case DriverStatus.rejected:
        return 'Rejected';
      case DriverStatus.suspended:
        return 'Suspended';
    }
  }

  // Adjusted to return Color logic in UI to keep models clean, but string is fine for now
  String get statusColor {
    switch (status) {
      case DriverStatus.pending:
        return 'orange';
      case DriverStatus.verified:
        return 'green';
      case DriverStatus.rejected:
        return 'red';
      case DriverStatus.suspended:
        return 'red';
    }
  }

  bool get canLogin => status == DriverStatus.verified && isActive;
}
