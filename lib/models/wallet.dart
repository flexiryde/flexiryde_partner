import 'package:cloud_firestore/cloud_firestore.dart';

enum PayoutStatus { processing, completed, failed }

enum PayoutSchedule { instant, daily, weekly, monthly }

class WalletTransaction {
  final String id;
  final String partnerId;
  final String orderId;
  final String orderDetails;
  final double amount;
  final DateTime timestamp;
  final String transactionType; // 'earning' or 'payout'
  final PayoutStatus? status;
  final String? transactionId; // Paystack transaction ID
  final String? failureReason;

  WalletTransaction({
    required this.id,
    required this.partnerId,
    required this.orderId,
    required this.orderDetails,
    required this.amount,
    required this.timestamp,
    required this.transactionType,
    this.status,
    this.transactionId,
    this.failureReason,
  });

  factory WalletTransaction.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    // Support both `orderId` and `bookingId` field names
    final orderId = (data['orderId'] ?? data['bookingId'] ?? '') as String;

    // timestamp may be null briefly after a FieldValue.serverTimestamp() write
    final ts = data['timestamp'];
    final timestamp = ts != null ? (ts as Timestamp).toDate() : DateTime.now();

    return WalletTransaction(
      id: doc.id,
      partnerId: data['partnerId'] ?? '',
      orderId: orderId,
      orderDetails: data['orderDetails'] ?? '',
      amount: (data['amount'] ?? 0.0).toDouble(),
      timestamp: timestamp,
      transactionType: data['transactionType'] ?? 'earning',
      status:
          data['status'] != null
              ? PayoutStatus.values.firstWhere(
                (e) => e.toString() == 'PayoutStatus.${data['status']}',
                orElse: () => PayoutStatus.processing,
              )
              : null,
      transactionId: data['transactionId'],
      failureReason: data['failureReason'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'partnerId': partnerId,
      'orderId': orderId,
      'orderDetails': orderDetails,
      'amount': amount,
      'timestamp': Timestamp.fromDate(timestamp),
      'transactionType': transactionType,
      'status': status?.toString().split('.').last,
      'transactionId': transactionId,
      'failureReason': failureReason,
    };
  }
}

class BankAccount {
  final String id;
  final String partnerId;
  final String accountNumber;
  final String accountName;
  final String bankCode;
  final String bankName;
  final bool isVerified;
  final bool isDefault;
  final DateTime createdAt;
  final DateTime? verifiedAt;

  BankAccount({
    required this.id,
    required this.partnerId,
    required this.accountNumber,
    required this.accountName,
    required this.bankCode,
    required this.bankName,
    required this.isVerified,
    required this.isDefault,
    required this.createdAt,
    this.verifiedAt,
  });

  factory BankAccount.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return BankAccount(
      id: doc.id,
      partnerId: data['partnerId'] ?? '',
      accountNumber: data['accountNumber'] ?? '',
      accountName: data['accountName'] ?? '',
      bankCode: data['bankCode'] ?? '',
      bankName: data['bankName'] ?? '',
      isVerified: data['isVerified'] ?? false,
      isDefault: data['isDefault'] ?? false,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      verifiedAt:
          data['verifiedAt'] != null
              ? (data['verifiedAt'] as Timestamp).toDate()
              : null,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'partnerId': partnerId,
      'accountNumber': accountNumber,
      'accountName': accountName,
      'bankCode': bankCode,
      'bankName': bankName,
      'isVerified': isVerified,
      'isDefault': isDefault,
      'createdAt': Timestamp.fromDate(createdAt),
      'verifiedAt': verifiedAt != null ? Timestamp.fromDate(verifiedAt!) : null,
    };
  }

  String get maskedAccountNumber {
    if (accountNumber.length <= 4) return accountNumber;
    return '******${accountNumber.substring(accountNumber.length - 4)}';
  }
}

class WalletSettings {
  final String partnerId;
  final PayoutSchedule payoutSchedule;
  final int? weeklyDay; // 1-7 (Monday-Sunday)
  final int? monthlyDay; // 1-31
  final String? payoutTime; // HH:mm format
  final double minimumPayoutAmount;
  final bool autoPayoutEnabled;

  WalletSettings({
    required this.partnerId,
    required this.payoutSchedule,
    this.weeklyDay,
    this.monthlyDay,
    this.payoutTime,
    this.minimumPayoutAmount = 100.0,
    this.autoPayoutEnabled = true,
  });

  factory WalletSettings.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return WalletSettings(
      partnerId: data['partnerId'] ?? '',
      payoutSchedule: PayoutSchedule.weekly,
      weeklyDay: 5, // Always default to Friday
      monthlyDay: data['monthlyDay'],
      payoutTime: data['payoutTime'],
      minimumPayoutAmount: () {
        final amount = (data['minimumPayoutAmount'] ?? 100.0).toDouble();
        return amount == 1000.0 ? 100.0 : amount;
      }(),
      autoPayoutEnabled: data['autoPayoutEnabled'] ?? true,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'partnerId': partnerId,
      'payoutSchedule': payoutSchedule.toString().split('.').last,
      'weeklyDay': weeklyDay,
      'monthlyDay': monthlyDay,
      'payoutTime': payoutTime,
      'minimumPayoutAmount': minimumPayoutAmount,
      'autoPayoutEnabled': autoPayoutEnabled,
    };
  }
}

class WalletBalance {
  final String partnerId;
  final double availableBalance;
  final double totalEarnings;
  final double totalPayouts;
  final DateTime lastUpdated;

  WalletBalance({
    required this.partnerId,
    required this.availableBalance,
    required this.totalEarnings,
    required this.totalPayouts,
    required this.lastUpdated,
  });

  factory WalletBalance.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return WalletBalance(
      partnerId: data['partnerId'] ?? '',
      availableBalance: (data['availableBalance'] ?? 0.0).toDouble(),
      totalEarnings: (data['totalEarnings'] ?? 0.0).toDouble(),
      totalPayouts: (data['totalPayouts'] ?? 0.0).toDouble(),
      lastUpdated: (data['lastUpdated'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'partnerId': partnerId,
      'availableBalance': availableBalance,
      'totalEarnings': totalEarnings,
      'totalPayouts': totalPayouts,
      'lastUpdated': Timestamp.fromDate(lastUpdated),
    };
  }
}
