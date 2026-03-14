import 'package:cloud_firestore/cloud_firestore.dart';

enum OrderStatus { pending, confirmed, ongoing, completed, cancelled, rejected }

enum OrderType { dropOff, fullDay, custom }

class Order {
  final String id;
  final String customerId;
  final String hostId;
  final String carId;
  final Map<String, dynamic> carData;
  final String customerName;
  final String customerPhone;
  final String customerEmail;
  final DateTime startDate;
  final DateTime endDate;
  final OrderType orderType;
  final OrderStatus status;
  final double totalAmount;
  final double? securityPrice;
  final double? bodyguardPrice;
  final String? pickupLocation;
  final String? dropoffLocation;
  final String? specialInstructions;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? rejectionReason;
  final bool isPaid;
  final String? paymentMethod;
  final String? transactionId;

  Order({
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
    required this.orderType,
    required this.status,
    required this.totalAmount,
    this.securityPrice,
    this.bodyguardPrice,
    this.pickupLocation,
    this.dropoffLocation,
    this.specialInstructions,
    required this.createdAt,
    this.updatedAt,
    this.rejectionReason,
    required this.isPaid,
    this.paymentMethod,
    this.transactionId,
  });

  factory Order.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return Order(
      id: doc.id,
      customerId: data['customerId'] ?? '',
      hostId: data['hostId'] ?? '',
      carId: data['carId'] ?? '',
      carData: data['carData'] as Map<String, dynamic>? ?? {},
      customerName: data['customerName'] ?? '',
      customerPhone: data['customerPhone'] ?? '',
      customerEmail: data['customerEmail'] ?? '',
      startDate: (data['startDate'] as Timestamp).toDate(),
      endDate: (data['endDate'] as Timestamp).toDate(),
      orderType: OrderType.values.firstWhere(
        (e) => e.toString() == 'OrderType.${data['orderType']}',
        orElse: () => OrderType.fullDay,
      ),
      status: OrderStatus.values.firstWhere(
        (e) => e.toString() == 'OrderStatus.${data['status']}',
        orElse: () => OrderStatus.pending,
      ),
      totalAmount: (data['totalAmount'] ?? 0.0).toDouble(),
      securityPrice: data['securityPrice']?.toDouble(),
      bodyguardPrice: data['bodyguardPrice']?.toDouble(),
      pickupLocation: data['pickupLocation'],
      dropoffLocation: data['dropoffLocation'],
      specialInstructions: data['specialInstructions'],
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt:
          data['updatedAt'] != null
              ? (data['updatedAt'] as Timestamp).toDate()
              : null,
      rejectionReason: data['rejectionReason'],
      isPaid: data['isPaid'] ?? false,
      paymentMethod: data['paymentMethod'],
      transactionId: data['transactionId'],
    );
  }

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
      'orderType': orderType.toString().split('.').last,
      'status': status.toString().split('.').last,
      'totalAmount': totalAmount,
      'securityPrice': securityPrice,
      'bodyguardPrice': bodyguardPrice,
      'pickupLocation': pickupLocation,
      'dropoffLocation': dropoffLocation,
      'specialInstructions': specialInstructions,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      'rejectionReason': rejectionReason,
      'isPaid': isPaid,
      'paymentMethod': paymentMethod,
      'transactionId': transactionId,
    };
  }

  Order copyWith({
    String? id,
    String? customerId,
    String? hostId,
    String? carId,
    Map<String, dynamic>? carData,
    String? customerName,
    String? customerPhone,
    String? customerEmail,
    DateTime? startDate,
    DateTime? endDate,
    OrderType? orderType,
    OrderStatus? status,
    double? totalAmount,
    double? securityPrice,
    double? bodyguardPrice,
    String? pickupLocation,
    String? dropoffLocation,
    String? specialInstructions,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? rejectionReason,
    bool? isPaid,
    String? paymentMethod,
    String? transactionId,
  }) {
    return Order(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      hostId: hostId ?? this.hostId,
      carId: carId ?? this.carId,
      carData: carData ?? this.carData,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      customerEmail: customerEmail ?? this.customerEmail,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      orderType: orderType ?? this.orderType,
      status: status ?? this.status,
      totalAmount: totalAmount ?? this.totalAmount,
      securityPrice: securityPrice ?? this.securityPrice,
      bodyguardPrice: bodyguardPrice ?? this.bodyguardPrice,
      pickupLocation: pickupLocation ?? this.pickupLocation,
      dropoffLocation: dropoffLocation ?? this.dropoffLocation,
      specialInstructions: specialInstructions ?? this.specialInstructions,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      isPaid: isPaid ?? this.isPaid,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      transactionId: transactionId ?? this.transactionId,
    );
  }

  // Helper methods
  bool get isActive =>
      status == OrderStatus.confirmed || status == OrderStatus.ongoing;
  bool get isCompleted => status == OrderStatus.completed;
  bool get isCancelled =>
      status == OrderStatus.cancelled || status == OrderStatus.rejected;
  bool get isPending => status == OrderStatus.pending;

  int get durationInDays {
    return endDate.difference(startDate).inDays + 1;
  }

  String get statusDisplayName {
    switch (status) {
      case OrderStatus.pending:
        return 'Pending';
      case OrderStatus.confirmed:
        return 'Confirmed';
      case OrderStatus.ongoing:
        return 'Ongoing';
      case OrderStatus.completed:
        return 'Completed';
      case OrderStatus.cancelled:
        return 'Cancelled';
      case OrderStatus.rejected:
        return 'Rejected';
    }
  }

  String get orderTypeDisplayName {
    switch (orderType) {
      case OrderType.dropOff:
        return 'Drop-off';
      case OrderType.fullDay:
        return 'Full Day';
      case OrderType.custom:
        return 'Custom';
    }
  }
}
