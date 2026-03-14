// Add this to your pubspec.yaml:
// flutter_paystack_max: ^1.0.6
//
// Paystack Test Card (for sandbox):
// Card Number: 5061460166976054667
// Expiry: 10/29
// CVV: 564
// PIN: 3310
//
// For production, use your real public key and verify transactions on your backend.

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../paystack_webview_screen.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class PromotionService {
  static final PromotionService instance = PromotionService._();
  PromotionService._();

  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  // Paystack public key only (secret key should be on server-side)
  static const String _paystackPublicKey =
      'pk_test_1e8eb7371d864d64848007e77d33d48c8efe24ca';

  // Start a promotion for a car
  Future<void> startPromotion({
    required String carId,
    required String planId,
  }) async {
    // TODO: Implement Firestore logic to create a promotion record
  }

  // Process payment via Paystack with webhook verification
  Future<bool> processPayment({
    required double amount,
    required String email,
    required String carId,
    required String planId,
    BuildContext? context,
  }) async {
    try {
      if (context == null) {
        print('Error: Context is required for payment modal');
        return false;
      }
      if (email.isEmpty) {
        print('Error: Email is required for payment');
        return false;
      }
      if (amount <= 0) {
        print('Error: Invalid amount for payment');
        return false;
      }
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        print('Error: User not authenticated');
        return false;
      }

      // Generate unique reference
      final reference = 'PROMO_${DateTime.now().millisecondsSinceEpoch}';

      // Create pending payment record in Firestore
      final paymentRecord = {
        'reference': reference,
        'carId': carId,
        'partnerId': currentUser.uid,
        'planId': planId,
        'amount': amount,
        'email': email,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      await _firestore.collection('promotion_payments').add(paymentRecord);

      // 1. Call your backend to get the Paystack payment URL
      final response = await http.post(
        Uri.parse(
          'https://us-central1-elites-chauffeur-mcmn9c.cloudfunctions.net/initPaystackPayment',
        ),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'amount': (amount * 100).toInt(), // Paystack expects kobo
          'email': email,
          'metadata': {
            'carId': carId,
            'planId': planId,
            'reference': reference,
          },
        }),
      );
      if (response.statusCode != 200) {
        print('Failed to initialize payment: ${response.body}');
        return false;
      }
      final data = jsonDecode(response.body);
      final paymentUrl = data['authorization_url'];
      final callbackUrl =
          'https://eliteschauffeur.com/payment-success'; // Set this to your Paystack redirect/callback URL

      if (paymentUrl == null) {
        print('No payment URL returned');
        return false;
      }

      // 2. Open the payment URL in a WebView
      final result = await Navigator.of(context).push(
        MaterialPageRoute(
          builder:
              (context) => PaystackWebViewScreen(
                paymentUrl: paymentUrl,
                callbackUrl: callbackUrl,
              ),
        ),
      );

      // 3. On success/failure, WebView closes and returns result
      if (result == true) {
        print('Payment successful via WebView');
        // Optionally, show a real-time payment status dialog
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => PaymentStatusDialog(reference: reference),
        );
        return true;
      } else {
        print('Payment cancelled or failed via WebView');
        return false;
      }
    } catch (e) {
      print('Error processing payment: $e');
      return false;
    }
  }

  // Check payment status (for UI updates)
  static Future<String> getPaymentStatus(String reference) async {
    try {
      final query =
          await _firestore
              .collection('promotion_payments')
              .where('reference', isEqualTo: reference)
              .limit(1)
              .get();

      if (query.docs.isNotEmpty) {
        return query.docs.first.data()['status'] ?? 'pending';
      }
      return 'not_found';
    } catch (e) {
      print('Error checking payment status: $e');
      return 'error';
    }
  }

  // Stream payment status for real-time updates
  static Stream<String> getPaymentStatusStream(String reference) {
    return _firestore
        .collection('promotion_payments')
        .where('reference', isEqualTo: reference)
        .limit(1)
        .snapshots()
        .map((snapshot) {
          if (snapshot.docs.isNotEmpty) {
            return snapshot.docs.first.data()['status'] ?? 'pending';
          }
          return 'not_found';
        });
  }

  // Get current user email
  static String? getCurrentUserEmail() {
    final user = FirebaseAuth.instance.currentUser;
    return user?.email;
  }

  // Get current user ID
  static String? getCurrentUserId() {
    final user = FirebaseAuth.instance.currentUser;
    return user?.uid;
  }
}

// Widget to show real-time payment status after WebView closes
class PaymentStatusDialog extends StatelessWidget {
  final String reference;
  const PaymentStatusDialog({super.key, required this.reference});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Verifying Payment...'),
      content: StreamBuilder<String>(
        stream: PromotionService.getPaymentStatusStream(reference),
        builder: (context, snapshot) {
          final status = snapshot.data ?? 'pending';
          if (status == 'success' || status == 'completed') {
            Future.delayed(const Duration(milliseconds: 500), () {
              Navigator.of(context).pop();
            });
            return const Text('Payment verified! Promotion will start soon.');
          } else if (status == 'failed') {
            Future.delayed(const Duration(milliseconds: 500), () {
              Navigator.of(context).pop();
            });
            return const Text('Payment failed. Please try again.');
          } else if (status == 'pending') {
            return Row(
              children: const [
                CircularProgressIndicator(),
                SizedBox(width: 16),
                Text('Waiting for confirmation...'),
              ],
            );
          } else {
            return Text('Status: $status');
          }
        },
      ),
    );
  }
}
