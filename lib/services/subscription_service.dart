// ignore_for_file: avoid_print, unused_import, unused_local_variable

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/subscription.dart';
import 'paystack_service.dart';
import 'notification_service.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:responsive_builder/responsive_builder.dart';

class SubscriptionService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get current partner ID
  static String get _currentPartnerId => _auth.currentUser?.uid ?? '';

  // Subscription plans configuration
  static const List<SubscriptionPlan> subscriptionPlans = [
    SubscriptionPlan(
      tier: SubscriptionTier.standard,
      name: 'Standard Partner',
      description: 'Basic partner features with standard commission',
      monthlyPrice: 0.0,
      commissionRate: 0.15,
      benefits: [
        'Access to customer bookings',
        'Standard commission rate (15%)',
        'Weekly payouts',
        'Basic support',
      ],
    ),
    SubscriptionPlan(
      tier: SubscriptionTier.elitePro,
      name: 'ElitePro Partner',
      description: 'Premium features with reduced commission',
      monthlyPrice: 12000.0,
      commissionRate: 0.10,
      benefits: [
        'Priority dispatch for high-value rides',
        'Reduced commission rate (10%)',
        'ElitePro verified badge',
        'Daily automatic payouts',
        'Advanced analytics dashboard',
        'Exclusive partner discounts',
        'Priority customer support',
      ],
      isPopular: true,
    ),
  ];

  // Get current partner subscription
  static Future<PartnerSubscription?> getCurrentSubscription() async {
    try {
      final doc =
          await _firestore
              .collection('partner_subscriptions')
              .doc(_currentPartnerId)
              .get();

      if (doc.exists) {
        return PartnerSubscription.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // Get subscription stream for real-time updates
  static Stream<PartnerSubscription?> getSubscriptionStream() {
    return _firestore
        .collection('partner_subscriptions')
        .doc(_currentPartnerId)
        .snapshots()
        .map((doc) {
          if (doc.exists) {
            return PartnerSubscription.fromFirestore(doc);
          }
          return null;
        });
  }

  // Create ElitePro subscription
  static Future<Map<String, dynamic>> createEliteProSubscription({
    required String cardToken,
    required String email,
  }) async {
    try {
      // First, create a customer in Paystack
      final customerResult = await _createPaystackCustomer(email);
      if (!customerResult['success']) {
        return customerResult;
      }

      final customerCode = customerResult['customer_code'];

      // Create subscription plan in Paystack
      final planResult = await _createPaystackPlan();
      if (!planResult['success']) {
        return planResult;
      }

      final planCode = planResult['plan_code'];

      // Create subscription in Paystack
      final subscriptionResult = await _createPaystackSubscription(
        customerCode: customerCode,
        planCode: planCode,
        cardToken: cardToken,
      );

      if (!subscriptionResult['success']) {
        // Send notification for payment failure
        await NotificationService.sendSubscriptionNotification(
          userId: _currentPartnerId,
          status: 'payment_failed',
          planName: 'ElitePro',
          amount: 12000.0,
          reason: subscriptionResult['message'],
        );

        return subscriptionResult;
      }

      final subscriptionCode = subscriptionResult['subscription_code'];

      // Save subscription to Firestore
      final subscription = PartnerSubscription(
        id: _currentPartnerId,
        partnerId: _currentPartnerId,
        tier: SubscriptionTier.elitePro,
        status: SubscriptionStatus.active,
        startDate: DateTime.now(),
        nextBillingDate: DateTime.now().add(const Duration(days: 30)),
        monthlyAmount: 12000.0,
        paystackSubscriptionCode: subscriptionCode,
        paystackCustomerCode: customerCode,
        createdAt: DateTime.now(),
      );

      await _firestore
          .collection('partner_subscriptions')
          .doc(_currentPartnerId)
          .set(subscription.toFirestore());

      // Send notification for successful subscription activation
      await NotificationService.sendSubscriptionNotification(
        userId: _currentPartnerId,
        status: 'activated',
        planName: 'ElitePro',
        amount: 12000.0,
      );

      return {
        'success': true,
        'message': 'ElitePro subscription created successfully!',
        'subscription': subscription,
      };
    } catch (e) {
      // Send notification for payment failure
      await NotificationService.sendSubscriptionNotification(
        userId: _currentPartnerId,
        status: 'payment_failed',
        planName: 'ElitePro',
        amount: 12000.0,
        reason: 'Technical error occurred',
      );

      return {'success': false, 'message': 'Error creating subscription: $e'};
    }
  }

  // Cancel subscription
  static Future<Map<String, dynamic>> cancelSubscription({
    String? reason,
  }) async {
    try {
      final subscription = await getCurrentSubscription();
      if (subscription == null) {
        return {'success': false, 'message': 'No active subscription found'};
      }

      if (subscription.paystackSubscriptionCode != null) {
        // Cancel subscription in Paystack
        final cancelResult = await _cancelPaystackSubscription(
          subscription.paystackSubscriptionCode!,
        );

        if (!cancelResult['success']) {
          return cancelResult;
        }
      }

      // Update subscription in Firestore
      await _firestore
          .collection('partner_subscriptions')
          .doc(_currentPartnerId)
          .update({
            'status': SubscriptionStatus.cancelled.toString().split('.').last,
            'cancellationReason': reason,
            'cancelledAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });

      // Send notification for subscription cancellation
      await NotificationService.sendSubscriptionNotification(
        userId: _currentPartnerId,
        status: 'cancelled',
        planName: 'ElitePro',
        reason: reason,
      );

      return {
        'success': true,
        'message': 'Subscription cancelled successfully',
      };
    } catch (e) {
      return {'success': false, 'message': 'Error cancelling subscription: $e'};
    }
  }

  // Get commission rate for partner
  static Future<CommissionRate> getCommissionRate() async {
    try {
      final subscription = await getCurrentSubscription();
      if (subscription != null &&
          subscription.isActive &&
          subscription.isElitePro) {
        return CommissionRate.elitePro;
      }
      return CommissionRate.standard;
    } catch (e) {
      return CommissionRate.standard;
    }
  }

  // Check if partner has ElitePro benefits
  static Future<bool> hasEliteProBenefits() async {
    try {
      final subscription = await getCurrentSubscription();
      return subscription != null &&
          subscription.isActive &&
          subscription.isElitePro;
    } catch (e) {
      return false;
    }
  }

  // Process subscription payment webhook
  static Future<void> processSubscriptionWebhook(
    Map<String, dynamic> webhookData,
  ) async {
    try {
      final event = webhookData['event'];
      final data = webhookData['data'];

      if (event == 'invoice.payment_successful') {
        await _handleSuccessfulPayment(data);
      } else if (event == 'invoice.payment_failed') {
        await _handleFailedPayment(data);
      } else if (event == 'subscription.disable') {
        await _handleSubscriptionDisabled(data);
      }
    } catch (e) {
      print('Error processing subscription webhook: $e');
    }
  }

  // Private methods for Paystack integration
  static Future<Map<String, dynamic>> _createPaystackCustomer(
    String email,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('https://api.paystack.co/customer'),
        headers: {
          'Authorization':
              'Bearer <PRODUCTION_SECRET_KEY>', // TODO: Replace with production key
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'email': email,
          'first_name': 'Partner',
          'last_name': 'Elites',
          'metadata': {
            'partner_id': _currentPartnerId,
            'type': 'partner_customer',
          },
        }),
      );

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200 && responseData['status']) {
        return {
          'success': true,
          'customer_code': responseData['data']['customer_code'],
        };
      } else {
        return {
          'success': false,
          'message': responseData['message'] ?? 'Failed to create customer',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> _createPaystackPlan() async {
    try {
      final response = await http.post(
        Uri.parse('https://api.paystack.co/plan'),
        headers: {
          'Authorization':
              'Bearer <PRODUCTION_SECRET_KEY>', // TODO: Replace with production key
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'name': 'ElitePro Monthly Subscription',
          'amount': 1200000, // 12,000 NGN in kobo
          'interval': 'monthly',
          'description': 'ElitePro Partner Subscription - Monthly',
          'currency': 'NGN',
          'metadata': {
            'partner_id': _currentPartnerId,
            'type': 'elitepro_subscription',
          },
        }),
      );

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200 && responseData['status']) {
        return {
          'success': true,
          'plan_code': responseData['data']['plan_code'],
        };
      } else {
        return {
          'success': false,
          'message': responseData['message'] ?? 'Failed to create plan',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> _createPaystackSubscription({
    required String customerCode,
    required String planCode,
    required String cardToken,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('https://api.paystack.co/subscription'),
        headers: {
          'Authorization':
              'Bearer <PRODUCTION_SECRET_KEY>', // TODO: Replace with production key
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'customer': customerCode,
          'plan': planCode,
          'authorization': cardToken,
          'metadata': {
            'partner_id': _currentPartnerId,
            'type': 'elitepro_subscription',
          },
        }),
      );

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200 && responseData['status']) {
        return {
          'success': true,
          'subscription_code': responseData['data']['subscription_code'],
        };
      } else {
        return {
          'success': false,
          'message': responseData['message'] ?? 'Failed to create subscription',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> _cancelPaystackSubscription(
    String subscriptionCode,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('https://api.paystack.co/subscription/disable'),
        headers: {
          'Authorization':
              'Bearer <PRODUCTION_SECRET_KEY>', // TODO: Replace with production key
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'code': subscriptionCode}),
      );

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200 && responseData['status']) {
        return {
          'success': true,
          'message': 'Subscription cancelled in Paystack',
        };
      } else {
        return {
          'success': false,
          'message': responseData['message'] ?? 'Failed to cancel subscription',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  static Future<void> _handleSuccessfulPayment(
    Map<String, dynamic> data,
  ) async {
    try {
      final subscriptionCode = data['subscription']['subscription_code'];

      // Update subscription next billing date
      await _firestore
          .collection('partner_subscriptions')
          .where('paystackSubscriptionCode', isEqualTo: subscriptionCode)
          .get()
          .then((querySnapshot) {
            if (querySnapshot.docs.isNotEmpty) {
              final doc = querySnapshot.docs.first;
              final subscription = PartnerSubscription.fromFirestore(doc);

              // Update next billing date (30 days from now)
              final nextBillingDate = DateTime.now().add(
                const Duration(days: 30),
              );

              doc.reference.update({
                'nextBillingDate': Timestamp.fromDate(nextBillingDate),
                'status': SubscriptionStatus.active.toString().split('.').last,
                'updatedAt': FieldValue.serverTimestamp(),
              });
            }
          });
    } catch (e) {
      print('Error handling successful payment: $e');
    }
  }

  static Future<void> _handleFailedPayment(Map<String, dynamic> data) async {
    try {
      final subscriptionCode = data['subscription']['subscription_code'];

      // Update subscription status to inactive after grace period
      await _firestore
          .collection('partner_subscriptions')
          .where('paystackSubscriptionCode', isEqualTo: subscriptionCode)
          .get()
          .then((querySnapshot) {
            if (querySnapshot.docs.isNotEmpty) {
              final doc = querySnapshot.docs.first;

              doc.reference.update({
                'status':
                    SubscriptionStatus.inactive.toString().split('.').last,
                'updatedAt': FieldValue.serverTimestamp(),
              });
            }
          });
    } catch (e) {
      print('Error handling failed payment: $e');
    }
  }

  static Future<void> _handleSubscriptionDisabled(
    Map<String, dynamic> data,
  ) async {
    try {
      final subscriptionCode = data['subscription_code'];

      // Update subscription status to cancelled
      await _firestore
          .collection('partner_subscriptions')
          .where('paystackSubscriptionCode', isEqualTo: subscriptionCode)
          .get()
          .then((querySnapshot) {
            if (querySnapshot.docs.isNotEmpty) {
              final doc = querySnapshot.docs.first;

              doc.reference.update({
                'status':
                    SubscriptionStatus.cancelled.toString().split('.').last,
                'cancelledAt': FieldValue.serverTimestamp(),
                'updatedAt': FieldValue.serverTimestamp(),
              });
            }
          });
    } catch (e) {
      print('Error handling subscription disabled: $e');
    }
  }
}
