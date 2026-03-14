// ignore_for_file: unused_import, avoid_print, unused_field

import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/wallet.dart';

class PaystackService {
  static const String _baseUrl = 'https://api.paystack.co';
  static const String _secretKey = 'sk_test_81f8b66160aefece77d2f001cc66c374e7e7b05f'; // Replace with actual secret key
  static const String _publicKey = 'pk_test_1e8eb7371d864d64848007e77d33d48c8efe24ca'; // Replace with actual public key
  
  // Headers for API requests
  static Map<String, String> get _headers => {
    'Authorization': 'Bearer $_secretKey',
    'Content-Type': 'application/json',
  };

  // Create a Paystack subaccount for a partner
  static Future<Map<String, dynamic>> createSubaccount({
    required String partnerId,
    required String businessName,
    required String settlementBank,
    required String accountNumber,
    required String accountName,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/subaccount'),
        headers: _headers,
        body: jsonEncode({
          'business_name': businessName,
          'settlement_bank': settlementBank,
          'account_number': accountNumber,
          'account_name': accountName,
          'percentage_charge': 0, // No additional charge on subaccount
          'description': 'Elites Chauffeur Partner Account',
          'primary_contact_email': 'partner@eliteschauffeur.com',
          'primary_contact_name': accountName,
          'primary_contact_phone': '+2340000000000',
          'metadata': {
            'partner_id': partnerId,
            'type': 'partner_subaccount'
          }
        }),
      );

      final data = jsonDecode(response.body);
      
      if (response.statusCode == 200 && data['status']) {
        // Store subaccount details in Firestore
        await FirebaseFirestore.instance
            .collection('partner_subaccounts')
            .doc(partnerId)
            .set({
          'subaccount_code': data['data']['subaccount_code'],
          'business_name': businessName,
          'settlement_bank': settlementBank,
          'account_number': accountNumber,
          'account_name': accountName,
          'partner_id': partnerId,
          'created_at': FieldValue.serverTimestamp(),
          'is_active': true,
        });
        
        return {
          'success': true,
          'subaccount_code': data['data']['subaccount_code'],
          'data': data['data']
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'Failed to create subaccount'
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Network error: $e'
      };
    }
  }

  // Resolve bank account number
  static Future<Map<String, dynamic>> resolveAccountNumber({
    required String accountNumber,
    required String bankCode,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/bank/resolve?account_number=$accountNumber&bank_code=$bankCode'),
        headers: _headers,
      );

      final data = jsonDecode(response.body);
      
      if (response.statusCode == 200 && data['status']) {
        return {
          'success': true,
          'account_name': data['data']['account_name'],
          'account_number': data['data']['account_number'],
          'bank_id': data['data']['bank_id'],
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'Failed to resolve account'
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Network error: $e'
      };
    }
  }

  // Get list of banks
  static Future<Map<String, dynamic>> getBanks() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/bank'),
        headers: _headers,
      );

      final data = jsonDecode(response.body);
      
      if (response.statusCode == 200 && data['status']) {
        return {
          'success': true,
          'banks': data['data'],
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'Failed to fetch banks'
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Network error: $e'
      };
    }
  }

  // Initiate transfer to partner's bank account
  static Future<Map<String, dynamic>> initiateTransfer({
    required String partnerId,
    required double amount,
    required String recipient,
    required String accountNumber,
    required String bankCode,
    required String reason,
  }) async {
    try {
      // First, create a transfer recipient
      final recipientResponse = await http.post(
        Uri.parse('$_baseUrl/transferrecipient'),
        headers: _headers,
        body: jsonEncode({
          'type': 'nuban',
          'name': recipient,
          'account_number': accountNumber,
          'bank_code': bankCode,
          'currency': 'NGN',
          'description': 'Payout for $recipient',
          'metadata': {
            'partner_id': partnerId,
            'type': 'partner_payout'
          }
        }),
      );

      final recipientData = jsonDecode(recipientResponse.body);
      
      if (!recipientData['status']) {
        return {
          'success': false,
          'message': recipientData['message'] ?? 'Failed to create recipient'
        };
      }

      final recipientCode = recipientData['data']['recipient_code'];

      // Then initiate the transfer
      final transferResponse = await http.post(
        Uri.parse('$_baseUrl/transfer'),
        headers: _headers,
        body: jsonEncode({
          'source': 'balance',
          'amount': (amount * 100).round(), // Convert to kobo
          'recipient': recipientCode,
          'reason': reason,
          'currency': 'NGN',
          'metadata': {
            'partner_id': partnerId,
            'type': 'partner_payout',
            'amount': amount,
          }
        }),
      );

      final transferData = jsonDecode(transferResponse.body);
      
      if (transferResponse.statusCode == 200 && transferData['status']) {
        // Store transfer details in Firestore
        final transferId = transferData['data']['id'].toString();
        
        await FirebaseFirestore.instance
            .collection('wallet_transactions')
            .add({
          'partnerId': partnerId,
          'orderId': '',
          'orderDetails': reason,
          'amount': amount,
          'timestamp': FieldValue.serverTimestamp(),
          'transactionType': 'payout',
          'status': 'processing',
          'transactionId': transferId,
          'failureReason': null,
        });

        return {
          'success': true,
          'transfer_id': transferId,
          'reference': transferData['data']['reference'],
          'data': transferData['data']
        };
      } else {
        return {
          'success': false,
          'message': transferData['message'] ?? 'Failed to initiate transfer'
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Network error: $e'
      };
    }
  }

  // Verify transfer status
  static Future<Map<String, dynamic>> verifyTransfer(String transferId) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/transfer/$transferId'),
        headers: _headers,
      );

      final data = jsonDecode(response.body);
      
      if (response.statusCode == 200 && data['status']) {
        return {
          'success': true,
          'status': data['data']['status'],
          'data': data['data']
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'Failed to verify transfer'
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Network error: $e'
      };
    }
  }

  // Process webhook for transfer updates
  static Future<void> processTransferWebhook(Map<String, dynamic> webhookData) async {
    try {
      final event = webhookData['event'];
      final data = webhookData['data'];
      
      if (event == 'transfer.success' || event == 'transfer.failed') {
        final transferId = data['id'].toString();
        final status = event == 'transfer.success' ? 'completed' : 'failed';
        final failureReason = event == 'transfer.failed' ? data['failure_reason'] : null;
        
        // Update transaction status in Firestore
        final querySnapshot = await FirebaseFirestore.instance
            .collection('wallet_transactions')
            .where('transactionId', isEqualTo: transferId)
            .get();
        
        if (querySnapshot.docs.isNotEmpty) {
          final doc = querySnapshot.docs.first;
          await doc.reference.update({
            'status': status,
            'failureReason': failureReason,
            'updatedAt': FieldValue.serverTimestamp(),
          });
          
          // If transfer was successful, update wallet balance
          if (status == 'completed') {
            final transactionData = doc.data();
            final partnerId = transactionData['partnerId'];
            final amount = transactionData['amount'];
            
            await _updateWalletBalance(partnerId, -amount);
          }
        }
      }
    } catch (e) {
      print('Error processing webhook: $e');
    }
  }

  // Update wallet balance
  static Future<void> _updateWalletBalance(String partnerId, double amountChange) async {
    try {
      final balanceDoc = await FirebaseFirestore.instance
          .collection('wallet_balances')
          .doc(partnerId)
          .get();
      
      if (balanceDoc.exists) {
        final currentBalance = balanceDoc.data()!['availableBalance'] ?? 0.0;
        final newBalance = currentBalance + amountChange;
        
        await balanceDoc.reference.update({
          'availableBalance': newBalance,
          'lastUpdated': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      print('Error updating wallet balance: $e');
    }
  }

  // Get subaccount balance
  static Future<Map<String, dynamic>> getSubaccountBalance(String subaccountCode) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/subaccount/$subaccountCode'),
        headers: _headers,
      );

      final data = jsonDecode(response.body);
      
      if (response.statusCode == 200 && data['status']) {
        return {
          'success': true,
          'balance': data['data']['settlement_balance'] ?? 0,
          'data': data['data']
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'Failed to get subaccount balance'
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Network error: $e'
      };
    }
  }
} 