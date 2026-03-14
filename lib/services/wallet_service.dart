// ignore_for_file: avoid_print

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/wallet.dart';
import 'paystack_service.dart';
import 'notification_service.dart';

class WalletService {
  // Get all verified bank accounts for the current partner
  static Future<List<BankAccount>> getBankAccounts() async {
    try {
      final querySnapshot =
          await _firestore
              .collection('bank_accounts')
              .where('partnerId', isEqualTo: _currentPartnerId)
              .where('isVerified', isEqualTo: true)
              .get();
      return querySnapshot.docs
          .map((doc) => BankAccount.fromFirestore(doc))
          .toList();
    } catch (e) {
      return [];
    }
  }

  // Set a bank account as default for the current partner
  static Future<void> setDefaultBankAccount(String accountId) async {
    final batch = _firestore.batch();
    final accountsQuery =
        await _firestore
            .collection('bank_accounts')
            .where('partnerId', isEqualTo: _currentPartnerId)
            .where('isVerified', isEqualTo: true)
            .get();
    for (final doc in accountsQuery.docs) {
      batch.update(doc.reference, {'isDefault': doc.id == accountId});
    }
    await batch.commit();
  }

  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get current partner ID
  static String get _currentPartnerId => _auth.currentUser?.uid ?? '';

  // Get wallet balance (one-time fetch)
  static Future<WalletBalance?> getWalletBalance() async {
    try {
      final doc =
          await _firestore
              .collection('wallet_balances')
              .doc(_currentPartnerId)
              .get();

      if (doc.exists) {
        return WalletBalance.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // Get wallet balance as a real-time stream so the UI updates automatically
  static Stream<WalletBalance?> getWalletBalanceStream() {
    return _firestore
        .collection('wallet_balances')
        .doc(_currentPartnerId)
        .snapshots()
        .map((doc) {
          if (doc.exists) {
            try {
              return WalletBalance.fromFirestore(doc);
            } catch (_) {
              return null;
            }
          }
          return null;
        });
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
    } catch (e) {}
  }

  // Add earning transaction
  static Future<void> addEarning({
    required String orderId,
    required String orderDetails,
    required double amount,
  }) async {
    try {
      // Add transaction record
      await _firestore.collection('wallet_transactions').add({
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
      final newAvailableBalance =
          (currentBalance?.availableBalance ?? 0) + amount;
      final newTotalEarnings = (currentBalance?.totalEarnings ?? 0) + amount;
      final newTotalPayouts = currentBalance?.totalPayouts ?? 0;

      await createOrUpdateWalletBalance(
        availableBalance: newAvailableBalance,
        totalEarnings: newTotalEarnings,
        totalPayouts: newTotalPayouts,
      );
    } catch (e) {}
  }

  // Get transaction history
  static Stream<List<WalletTransaction>> getTransactionHistory() {
    return _firestore
        .collection('wallet_transactions')
        .where('partnerId', isEqualTo: _currentPartnerId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs
                  .map((doc) => WalletTransaction.fromFirestore(doc))
                  .toList(),
        );
  }

  // Get earnings only
  static Stream<List<WalletTransaction>> getEarningsHistory() {
    return _firestore
        .collection('wallet_transactions')
        .where('partnerId', isEqualTo: _currentPartnerId)
        .where('transactionType', isEqualTo: 'earning')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs
                  .map((doc) => WalletTransaction.fromFirestore(doc))
                  .toList(),
        );
  }

  // Get payouts only
  static Stream<List<WalletTransaction>> getPayoutsHistory() {
    return _firestore
        .collection('wallet_transactions')
        .where('partnerId', isEqualTo: _currentPartnerId)
        .where('transactionType', isEqualTo: 'payout')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs
                  .map((doc) => WalletTransaction.fromFirestore(doc))
                  .toList(),
        );
  }

  // Get bank account
  static Future<BankAccount?> getBankAccount() async {
    try {
      final querySnapshot =
          await _firestore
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
      await _firestore.collection('bank_accounts').add({
        'partnerId': _currentPartnerId,
        'accountNumber': accountNumber,
        'accountName': accountName,
        'bankCode': bankCode,
        'bankName': bankName,
        'isVerified': true,
        'createdAt': FieldValue.serverTimestamp(),
        'verifiedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {}
  }

  // Get wallet settings
  static Future<WalletSettings?> getWalletSettings() async {
    try {
      final doc =
          await _firestore
              .collection('wallet_settings')
              .doc(_currentPartnerId)
              .get();

      if (doc.exists) {
        return WalletSettings.fromFirestore(doc);
      }
      return null;
    } catch (e) {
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
            'minimumPayoutAmount': minimumPayoutAmount ?? 100.0,
            'autoPayoutEnabled': autoPayoutEnabled ?? true,
          });
    } catch (e) {}
  }

  // Initiate payout (Creates a pending withdrawal request)
  static Future<Map<String, dynamic>> initiatePayout(double amount) async {
    try {
      // Get bank account
      final bankAccount = await getBankAccount();
      if (bankAccount == null) {
        return {
          'success': false,
          'message':
              'No verified bank account found. Please add your bank account first.',
        };
      }

      // Perform a Firestore transaction to ensure atomic deduction and prevent double-spending
      final result = await _firestore.runTransaction((transaction) async {
        final balanceRef = _firestore
            .collection('wallet_balances')
            .doc(_currentPartnerId);
        final balanceSnapshot = await transaction.get(balanceRef);

        if (!balanceSnapshot.exists) {
          return {'success': false, 'message': 'Wallet balance not found.'};
        }

        final currentData = balanceSnapshot.data()!;
        final availableBalance =
            (currentData['availableBalance'] as num?)?.toDouble() ?? 0.0;

        if (availableBalance < amount) {
          return {
            'success': false,
            'message': 'Insufficient balance for payout.',
          };
        }

        // Deduct from available balance (Note: Not adding to totalPayouts until Admin approves)
        transaction.update(balanceRef, {
          'availableBalance': FieldValue.increment(-amount),
          'lastUpdated': FieldValue.serverTimestamp(),
        });

        // Create the withdrawal request
        final requestRef = _firestore.collection('withdrawal_requests').doc();
        transaction.set(requestRef, {
          'partnerId': _currentPartnerId,
          'amount': amount,
          'bankName': bankAccount.bankName,
          'accountNumber': bankAccount.accountNumber,
          'accountName': bankAccount.accountName,
          'bankCode': bankAccount.bankCode,
          'status': 'pending', // 'pending', 'completed', 'rejected'
          'createdAt': FieldValue.serverTimestamp(),
        });

        // Create a wallet transaction so partner sees it as pending in Payouts tab
        final walletTxRef = _firestore.collection('wallet_transactions').doc();
        transaction.set(walletTxRef, {
          'partnerId': _currentPartnerId,
          'orderId': requestRef.id,
          'orderDetails': 'Manual Withdrawal',
          'amount': amount,
          'timestamp': FieldValue.serverTimestamp(),
          'transactionType': 'payout',
          'status': 'processing',
          'transactionId': null,
          'failureReason': null,
        });

        return {
          'success': true,
          'transfer_id': requestRef.id,
          'message':
              'Withdrawal request submitted successfully. It is pending admin approval.',
        };
      });

      if (result['success'] == true) {
        // Send notification for initiated payout
        await NotificationService.sendPayoutNotification(
          userId: _currentPartnerId,
          amount: amount,
          status: 'initiated',
          transactionId: result['transfer_id']?.toString(),
        );
      }

      return result;
    } catch (e) {
      return {'success': false, 'message': 'Error initiating payout: $e'};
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
        // Send notification for successful verification
        await NotificationService.sendBankAccountNotification(
          userId: _currentPartnerId,
          status: 'verified',
          bankName: result['bank_name'],
          accountNumber: accountNumber,
        );

        return {
          'success': true,
          'account_name': result['account_name'],
          'account_number': result['account_number'],
        };
      } else {
        // Send notification for failed verification
        await NotificationService.sendBankAccountNotification(
          userId: _currentPartnerId,
          status: 'verification_failed',
          accountNumber: accountNumber,
        );

        return {
          'success': false,
          'message': result['message'] ?? 'Failed to verify account.',
        };
      }
    } catch (e) {
      // Send notification for failed verification
      await NotificationService.sendBankAccountNotification(
        userId: _currentPartnerId,
        status: 'verification_failed',
        accountNumber: accountNumber,
      );

      return {'success': false, 'message': 'Error verifying account: $e'};
    }
  }

  // Get banks list
  static Future<Map<String, dynamic>> getBanksList() async {
    try {
      return await PaystackService.getBanks();
    } catch (e) {
      return {'success': false, 'message': 'Error fetching banks: $e'};
    }
  }

  // Check if partner has subaccount
  static Future<bool> hasSubaccount() async {
    try {
      final doc =
          await _firestore
              .collection('partner_subaccounts')
              .doc(_currentPartnerId)
              .get();

      return doc.exists && doc.data()?['is_active'] == true;
    } catch (e) {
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
      return {'success': false, 'message': 'Error creating subaccount: $e'};
    }
  }

  // Check if it's time for scheduled payout
  static Future<bool> shouldProcessScheduledPayout() async {
    try {
      final settings = await getWalletSettings();
      if (settings == null || !settings.autoPayoutEnabled) return false;

      final balance = await getWalletBalance();
      if (balance == null ||
          balance.availableBalance < settings.minimumPayoutAmount) {
        return false;
      }

      final now = DateTime.now();

      switch (settings.payoutSchedule) {
        case PayoutSchedule.weekly:
          final weeklyDay = settings.weeklyDay ?? 5; // Default to Friday
          return now.weekday == weeklyDay;

        case PayoutSchedule.monthly:
          final monthlyDay = settings.monthlyDay ?? 1; // Default to 1st
          return now.day == monthlyDay;

        case PayoutSchedule.daily:
          return true; // Daily payouts should be processed every day

        case PayoutSchedule.instant:
        default:
          return false; // Instant payouts are manual only
      }
    } catch (e) {
      return false;
    }
  }

  // Process automated payout for standard partners
  static Future<Map<String, dynamic>> processScheduledPayout() async {
    try {
      final settings = await getWalletSettings();
      if (settings == null) {
        return {'success': false, 'message': 'No wallet settings found'};
      }

      final balance = await getWalletBalance();
      if (balance == null) {
        return {'success': false, 'message': 'No wallet balance found'};
      }

      // Check minimum payout amount
      if (balance.availableBalance < settings.minimumPayoutAmount) {
        return {
          'success': false,
          'message':
              'Available balance (₦${balance.availableBalance}) is below minimum payout amount (₦${settings.minimumPayoutAmount})',
        };
      }

      // Check if bank account exists
      final bankAccount = await getBankAccount();
      if (bankAccount == null) {
        return {
          'success': false,
          'message': 'No verified bank account found for automatic payout',
        };
      }

      // Check if it's time for payout
      if (!await shouldProcessScheduledPayout()) {
        return {
          'success': false,
          'message': 'Not time for scheduled payout yet',
        };
      }

      // Check if payout was already processed today
      final today = DateTime.now();
      final todayStart = DateTime(today.year, today.month, today.day);
      final todayEnd = todayStart.add(const Duration(days: 1));

      final recentPayouts =
          await _firestore
              .collection('wallet_transactions')
              .where('partnerId', isEqualTo: _currentPartnerId)
              .where('transactionType', isEqualTo: 'payout')
              .where(
                'timestamp',
                isGreaterThanOrEqualTo: Timestamp.fromDate(todayStart),
              )
              .where('timestamp', isLessThan: Timestamp.fromDate(todayEnd))
              .get();

      if (recentPayouts.docs.isNotEmpty) {
        return {
          'success': false,
          'message': 'Scheduled payout already processed today',
        };
      }

      // Process the payout
      final payoutResult = await initiatePayout(balance.availableBalance);

      if (payoutResult['success']) {
        // Log the scheduled payout
        await _firestore.collection('scheduled_payouts').add({
          'partnerId': _currentPartnerId,
          'amount': balance.availableBalance,
          'schedule': settings.payoutSchedule.toString().split('.').last,
          'processedAt': FieldValue.serverTimestamp(),
          'status': 'completed',
          'transactionId': payoutResult['transfer_id'],
        });

        return {
          'success': true,
          'message': 'Scheduled payout processed successfully',
          'amount': balance.availableBalance,
          'transactionId': payoutResult['transfer_id'],
        };
      } else {
        // Log failed payout attempt
        await _firestore.collection('scheduled_payouts').add({
          'partnerId': _currentPartnerId,
          'amount': balance.availableBalance,
          'schedule': settings.payoutSchedule.toString().split('.').last,
          'processedAt': FieldValue.serverTimestamp(),
          'status': 'failed',
          'error': payoutResult['message'],
        });

        return payoutResult;
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error processing scheduled payout: $e',
      };
    }
  }

  // Get next payout date for display
  static Future<DateTime?> getNextPayoutDate() async {
    try {
      final settings = await getWalletSettings();
      if (settings == null) return null;

      final now = DateTime.now();

      switch (settings.payoutSchedule) {
        case PayoutSchedule.weekly:
          final weeklyDay = settings.weeklyDay ?? 5; // Default to Friday
          int daysUntilNext = (weeklyDay - now.weekday) % 7;
          if (daysUntilNext == 0) {
            daysUntilNext = 7; // If today is the day, next week
          }
          return DateTime(now.year, now.month, now.day + daysUntilNext);

        case PayoutSchedule.monthly:
          final monthlyDay = settings.monthlyDay ?? 1; // Default to 1st
          if (now.day < monthlyDay) {
            return DateTime(now.year, now.month, monthlyDay);
          } else {
            final nextMonth = DateTime(now.year, now.month + 1, monthlyDay);
            return nextMonth;
          }

        case PayoutSchedule.daily:
          return DateTime(now.year, now.month, now.day + 1);

        case PayoutSchedule.instant:
        default:
          return null;
      }
    } catch (e) {
      return null;
    }
  }

  // Get scheduled payout status
  static Future<Map<String, dynamic>> getScheduledPayoutStatus() async {
    try {
      final settings = await getWalletSettings();
      if (settings == null) {
        return {'enabled': false, 'message': 'No payout schedule configured'};
      }

      final balance = await getWalletBalance();
      final bankAccount = await getBankAccount();
      final nextPayoutDate = await getNextPayoutDate();
      final shouldProcess = await shouldProcessScheduledPayout();

      return {
        'enabled': settings.autoPayoutEnabled,
        'schedule': settings.payoutSchedule.toString().split('.').last,
        'hasBalance':
            balance != null &&
            balance.availableBalance >= settings.minimumPayoutAmount,
        'hasBankAccount': bankAccount != null,
        'nextPayoutDate': nextPayoutDate,
        'shouldProcess': shouldProcess,
        'minimumAmount': settings.minimumPayoutAmount,
        'availableBalance': balance?.availableBalance ?? 0.0,
      };
    } catch (e) {
      return {'enabled': false, 'message': 'Error checking payout status'};
    }
  }
}
