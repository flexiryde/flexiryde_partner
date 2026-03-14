import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

enum SubscriptionTier { standard, elitePro }

enum SubscriptionStatus { active, inactive, pending, cancelled, expired }

enum PartnerTier {
  standard(0.15), // 15% commission
  elitePro(0.10); // 10% commission

  final double commissionRate;
  const PartnerTier(this.commissionRate);
}

enum CommissionRate {
  standard(0.15), // 15% commission
  elitePro(0.10); // 10% commission

  final double value;
  const CommissionRate(this.value);
}

class PartnerSubscription {
  final String id;
  final String partnerId;
  final SubscriptionTier tier;
  final SubscriptionStatus status;
  final DateTime startDate;
  final DateTime? endDate;
  final DateTime nextBillingDate;
  final double monthlyAmount;
  final String? paystackSubscriptionCode;
  final String? paystackCustomerCode;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? cancellationReason;
  final DateTime? cancelledAt;

  PartnerSubscription({
    required this.id,
    required this.partnerId,
    required this.tier,
    required this.status,
    required this.startDate,
    this.endDate,
    required this.nextBillingDate,
    required this.monthlyAmount,
    this.paystackSubscriptionCode,
    this.paystackCustomerCode,
    required this.createdAt,
    this.updatedAt,
    this.cancellationReason,
    this.cancelledAt,
  });

  factory PartnerSubscription.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return PartnerSubscription(
      id: doc.id,
      partnerId: data['partnerId'] ?? '',
      tier: SubscriptionTier.values.firstWhere(
        (e) => e.toString() == 'SubscriptionTier.${data['tier']}',
        orElse: () => SubscriptionTier.standard,
      ),
      status: SubscriptionStatus.values.firstWhere(
        (e) => e.toString() == 'SubscriptionStatus.${data['status']}',
        orElse: () => SubscriptionStatus.inactive,
      ),
      startDate: (data['startDate'] as Timestamp).toDate(),
      endDate:
          data['endDate'] != null
              ? (data['endDate'] as Timestamp).toDate()
              : null,
      nextBillingDate: (data['nextBillingDate'] as Timestamp).toDate(),
      monthlyAmount: (data['monthlyAmount'] ?? 0.0).toDouble(),
      paystackSubscriptionCode: data['paystackSubscriptionCode'],
      paystackCustomerCode: data['paystackCustomerCode'],
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt:
          data['updatedAt'] != null
              ? (data['updatedAt'] as Timestamp).toDate()
              : null,
      cancellationReason: data['cancellationReason'],
      cancelledAt:
          data['cancelledAt'] != null
              ? (data['cancelledAt'] as Timestamp).toDate()
              : null,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'partnerId': partnerId,
      'tier': tier.toString().split('.').last,
      'status': status.toString().split('.').last,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': endDate != null ? Timestamp.fromDate(endDate!) : null,
      'nextBillingDate': Timestamp.fromDate(nextBillingDate),
      'monthlyAmount': monthlyAmount,
      'paystackSubscriptionCode': paystackSubscriptionCode,
      'paystackCustomerCode': paystackCustomerCode,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      'cancellationReason': cancellationReason,
      'cancelledAt':
          cancelledAt != null ? Timestamp.fromDate(cancelledAt!) : null,
    };
  }

  bool get isActive => status == SubscriptionStatus.active;
  bool get isElitePro => tier == SubscriptionTier.elitePro;
  CommissionRate get commissionRate =>
      isElitePro ? CommissionRate.elitePro : CommissionRate.standard;
}

class SubscriptionBenefit {
  final String title;
  final String description;
  final IconData icon;
  final bool isEliteProOnly;

  const SubscriptionBenefit({
    required this.title,
    required this.description,
    required this.icon,
    this.isEliteProOnly = false,
  });
}

class SubscriptionPlan {
  final SubscriptionTier tier;
  final String name;
  final String description;
  final double monthlyPrice;
  final double commissionRate;
  final List<String> benefits;
  final bool isPopular;

  const SubscriptionPlan({
    required this.tier,
    required this.name,
    required this.description,
    required this.monthlyPrice,
    required this.commissionRate,
    required this.benefits,
    this.isPopular = false,
  });
}
