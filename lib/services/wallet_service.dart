// ignore_for_file: avoid_print

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/wallet.dart';
import 'paystack_service.dart';

class WalletService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get current partner ID
  static String get _currentPartnerId => _auth.currentUser?.uid ?? '';

  // Get wallet balance
  static Future<WalletBalance?> getWalletBalance() async {
    try {
      final doc = await _firestore
          .collection('wallet_balances')
          .doc(_currentPartnerId)
          .get();
      
      if (doc.exists) {
        return WalletBalance.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      print('Error getting wallet balance: $e');
      return null;
    }
  }

  // Create or update wallet balance
  static Future<void> createOrUpdateWalletBalance({
    required double availableBalance,
    required double totalEarnings,
    required double totalPayouts,
  }) async {
    try {
      await _firestore
          .collection('wallet_balances')
          .doc(_currentPartnerId)
          .set({
        'partnerId': _currentPartnerId,
        'availableBalance': availableBalance,
        'totalEarnings': totalEarnings,
        'totalPayouts': totalPayouts,
        'lastUpdated': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error creating/updating wallet balance: $e');
    }
  }

  // Add earning transaction
  static Future<void> addEarning({
    required String orderId,
    required String orderDetails,
    required double amount,
  }) async {
    try {
      // Add transaction record
      await _firestore
          .collection('wallet_transactions')
          .add({
        'partnerId': _currentPartnerId,
        'orderId': orderId,
        'orderDetails': orderDetails,
        'amount': amount,
        'timestamp': FieldValue.serverTimestamp(),
        'transactionType': 'earning',
        'status': null,
        'transactionId': null,
        'failureReason': null,
      });

      // Update wallet balance
      final currentBalance = await getWalletBalance();
      final newAvailableBalance = (currentBalance?.availableBalance ?? 0) + amount;
      final newTotalEarnings = (currentBalance?.totalEarnings ?? 0) + amount;
      final newTotalPayouts = currentBalance?.totalPayouts ?? 0;

      await createOrUpdateWalletBalance(
        availableBalance: newAvailableBalance,
        totalEarnings: newTotalEarnings,
        totalPayouts: newTotalPayouts,
      );
    } catch (e) {
      print('Error adding earning: $e');
    }
  }

  // Get transaction history
  static Stream<List<WalletTransaction>> getTransactionHistory() {
    return _firestore
        .collection('wallet_transactions')
        .where('partnerId', isEqualTo: _currentPartnerId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => WalletTransaction.fromFirestore(doc))
            .toList());
  }

  // Get earnings only
  static Stream<List<WalletTransaction>> getEarningsHistory() {
    return _firestore
        .collection('wallet_transactions')
        .where('partnerId', isEqualTo: _currentPartnerId)
        .where('transactionType', isEqualTo: 'earning')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => WalletTransaction.fromFirestore(doc))
            .toList());
  }

  // Get payouts only
  static Stream<List<WalletTransaction>> getPayoutsHistory() {
    return _firestore
        .collection('wallet_transactions')
        .where('partnerId', isEqualTo: _currentPartnerId)
        .where('transactionType', isEqualTo: 'payout')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => WalletTransaction.fromFirestore(doc))
            .toList());
  }

  // Get bank account
  static Future<BankAccount?> getBankAccount() async {
    try {
      final querySnapshot = await _firestore
          .collection('bank_accounts')
          .where('partnerId', isEqualTo: _currentPartnerId)
          .where('isVerified', isEqualTo: true)
          .limit(1)
          .get();
      
      if (querySnapshot.docs.isNotEmpty) {
        return BankAccount.fromFirestore(querySnapshot.docs.first);
      }
      return null;
    } catch (e) {
      print('Error getting bank account: $e');
      return null;
    }
  }

  // Save bank account
  static Future<void> saveBankAccount({
    required String accountNumber,
    required String accountName,
    required String bankCode,
    required String bankName,
  }) async {
    try {
      await _firestore
          .collection('bank_accounts')
          .add({
        'partnerId': _currentPartnerId,
        'accountNumber': accountNumber,
        'accountName': accountName,
        'bankCode': bankCode,
        'bankName': bankName,
        'isVerified': true,
        'createdAt': FieldValue.serverTimestamp(),
        'verifiedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error saving bank account: $e');
    }
  }

  // Get wallet settings
  static Future<WalletSettings?> getWalletSettings() async {
    try {
      final doc = await _firestore
          .collection('wallet_settings')
          .doc(_currentPartnerId)
          .get();
      
      if (doc.exists) {
        return WalletSettings.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      print('Error getting wallet settings: $e');
      return null;
    }
  }

  // Save wallet settings
  static Future<void> saveWalletSettings({
    required PayoutSchedule payoutSchedule,
    int? weeklyDay,
    int? monthlyDay,
    String? payoutTime,
    double? minimumPayoutAmount,
    bool? autoPayoutEnabled,
  }) async {
    try {
      await _firestore
          .collection('wallet_settings')
          .doc(_currentPartnerId)
          .set({
        'partnerId': _currentPartnerId,
        'payoutSchedule': payoutSchedule.toString().split('.').last,
        'weeklyDay': weeklyDay,
        'monthlyDay': monthlyDay,
        'payoutTime': payoutTime,
        'minimumPayoutAmount': minimumPayoutAmount ?? 1000.0,
        'autoPayoutEnabled': autoPayoutEnabled ?? true,
      });
    } catch (e) {
      print('Error saving wallet settings: $e');
    }
  }

  // Initiate payout
  static Future<Map<String, dynamic>> initiatePayout(double amount) async {
    try {
      // Get bank account
      final bankAccount = await getBankAccount();
      if (bankAccount == null) {
        return {
          'success': false,
          'message': 'No verified bank account found. Please add your bank account first.'
        };
      }

      // Get current balance
      final currentBalance = await getWalletBalance();
      if (currentBalance == null || currentBalance.availableBalance < amount) {
        return {
          'success': false,
          'message': 'Insufficient balance for payout.'
        };
      }

      // Initiate transfer via Paystack
      final transferResult = await PaystackService.initiateTransfer(
        partnerId: _currentPartnerId,
        amount: amount,
        recipient: bankAccount.accountName,
        accountNumber: bankAccount.accountNumber,
        bankCode: bankAccount.bankCode,
        reason: 'Partner payout from Elites Chauffeur',
      );

      if (transferResult['success']) {
        // Update wallet balance immediately
        final newAvailableBalance = currentBalance.availableBalance - amount;
        final newTotalPayouts = currentBalance.totalPayouts + amount;

        await createOrUpdateWalletBalance(
          availableBalance: newAvailableBalance,
          totalEarnings: currentBalance.totalEarnings,
          totalPayouts: newTotalPayouts,
        );

        return {
          'success': true,
          'transfer_id': transferResult['transfer_id'],
          'message': 'Payout initiated successfully. You will receive the funds shortly.'
        };
      } else {
        return {
          'success': false,
          'message': transferResult['message'] ?? 'Failed to initiate payout.'
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error initiating payout: $e'
      };
    }
  }

  // Verify bank account
  static Future<Map<String, dynamic>> verifyBankAccount({
    required String accountNumber,
    required String bankCode,
  }) async {
    try {
      final result = await PaystackService.resolveAccountNumber(
        accountNumber: accountNumber,
        bankCode: bankCode,
      );

      if (result['success']) {
        return {
          'success': true,
          'account_name': result['account_name'],
          'account_number': result['account_number'],
        };
      } else {
        return {
          'success': false,
          'message': result['message'] ?? 'Failed to verify account.'
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error verifying account: $e'
      };
    }
  }

  // Get banks list
  static Future<Map<String, dynamic>> getBanksList() async {
    try {
      return await PaystackService.getBanks();
    } catch (e) {
      return {
        'success': false,
        'message': 'Error fetching banks: $e'
      };
    }
  }

  // Check if partner has subaccount
  static Future<bool> hasSubaccount() async {
    try {
      final doc = await _firestore
          .collection('partner_subaccounts')
          .doc(_currentPartnerId)
          .get();
      
      return doc.exists && doc.data()?['is_active'] == true;
    } catch (e) {
      print('Error checking subaccount: $e');
      return false;
    }
  }

  // Create subaccount for partner
  static Future<Map<String, dynamic>> createSubaccount({
    required String businessName,
    required String settlementBank,
    required String accountNumber,
    required String accountName,
  }) async {
    try {
      return await PaystackService.createSubaccount(
        partnerId: _currentPartnerId,
        businessName: businessName,
        settlementBank: settlementBank,
        accountNumber: accountNumber,
        accountName: accountName,
      );
    } catch (e) {
      return {
        'success': false,
        'message': 'Error creating subaccount: $e'
      };
    }
  }
} 