// ignore_for_file: unused_import, unused_field, deprecated_member_use, unnecessary_brace_in_string_interps, use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:intl/intl.dart';
import 'models/wallet.dart';
import 'services/wallet_service.dart';
import 'services/paystack_service.dart';
import 'theme/app_theme.dart';
import 'services/subscription_service.dart';
import 'partner_subscription_screen.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:responsive_builder/responsive_builder.dart';

class PartnerWalletScreen extends StatefulWidget {
  const PartnerWalletScreen({super.key});

  @override
  State<PartnerWalletScreen> createState() => _PartnerWalletScreenState();
}

class _PartnerWalletScreenState extends State<PartnerWalletScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  WalletBalance? _walletBalance;
  List<BankAccount> _bankAccounts = [];
  BankAccount? _defaultBankAccount;
  WalletSettings? _walletSettings;
  bool _isLoading = true;
  bool _isWithdrawing = false;
  bool _showAddBankAccount = false;
  bool _isElitePro = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic),
    );

    _animationController.forward();
    _loadWalletData();
    _loadSubscriptionStatus();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadWalletData() async {
    setState(() => _isLoading = true);

    try {
      final balance = await WalletService.getWalletBalance();
      final bankAccounts =
          await WalletService.getBankAccounts(); // returns List<BankAccount>
      final settings = await WalletService.getWalletSettings();

      BankAccount? defaultAccount;
      if (bankAccounts.isNotEmpty) {
        defaultAccount = bankAccounts.firstWhere(
          (b) => b.isDefault == true,
          orElse: () => bankAccounts.first,
        );
      }

      setState(() {
        _walletBalance = balance;
        _bankAccounts = bankAccounts;
        _defaultBankAccount = defaultAccount;
        _walletSettings = settings;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showErrorSnackBar('Error loading wallet data: $e');
    }
  }

  Future<void> _loadSubscriptionStatus() async {
    final sub = await SubscriptionService.getCurrentSubscription();
    setState(() {
      _isElitePro = sub?.isElitePro == true && sub?.isActive == true;
    });
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.errorColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.successColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _initiateWithdrawal() async {
    if (_walletBalance == null || _walletBalance!.availableBalance <= 0) {
      _showErrorSnackBar('No available balance to withdraw');
      return;
    }

    if (_defaultBankAccount == null) {
      setState(() => _showAddBankAccount = true);
      return;
    }

    final confirmed = await _showWithdrawalConfirmation();
    if (!confirmed) return;

    setState(() => _isWithdrawing = true);

    try {
      final result = await WalletService.initiatePayout(
        _walletBalance!.availableBalance,
      );

      if (result['success']) {
        // Send withdrawal requested email notification
        try {
          await FirebaseFunctions.instanceFor(region: 'us-central1')
              .httpsCallable('sendWithdrawalRequestedEmail')
              .call({
                'amount': _walletBalance!.availableBalance,
                'bankName': _defaultBankAccount?.bankName ?? '',
                'accountNumber': _defaultBankAccount?.accountNumber ?? '',
              });
        } catch (emailError) {
          debugPrint('Email notification error (non-blocking): $emailError');
        }

        _showSuccessSnackBar('Withdrawal initiated successfully!');
        await _loadWalletData(); // Refresh data
      } else {
        _showErrorSnackBar(
          result['message'] ?? 'Failed to initiate withdrawal',
        );
      }
    } catch (e) {
      _showErrorSnackBar('Error: $e');
    } finally {
      setState(() => _isWithdrawing = false);
    }
  }

  Future<bool> _showWithdrawalConfirmation() async {
    return await showDialog<bool>(
          context: context,
          builder:
              (context) => AlertDialog(
                backgroundColor: AppTheme.surfaceColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                title: Text(
                  'Confirm Withdrawal',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                content: Text(
                  'You are about to withdraw ₦${NumberFormat('#,##0').format(_walletBalance?.availableBalance ?? 0)} to your ${_defaultBankAccount?.bankName} account (******${_defaultBankAccount?.accountNumber.substring(_defaultBankAccount!.accountNumber.length - 4)}). Proceed?',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: Text(
                      'Cancel',
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.successColor,
                      foregroundColor: AppTheme.textPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Confirm'),
                  ),
                ],
              ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppTheme.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Wallet',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, color: AppTheme.textPrimary),
            onPressed: _loadWalletData,
          ),
        ],
      ),
      body:
          _isLoading
              ? Center(
                child: CircularProgressIndicator(color: AppTheme.accentColor),
              )
              : SlideTransition(
                position: _slideAnimation,
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        _buildBalanceCard(),
                        const SizedBox(height: 24),
                        _buildPayoutControls(),
                        const SizedBox(height: 24),
                        _buildBankAccountSection(),
                        const SizedBox(height: 24),
                        _buildTransactionHistory(),
                      ],
                    ),
                  ),
                ),
              ),
    );
  }

  Widget _buildBalanceCard() {
    return StreamBuilder<WalletBalance?>(
      stream: WalletService.getWalletBalanceStream(),
      builder: (context, snapshot) {
        // Update _walletBalance so _initiateWithdrawal uses the live value
        final live = snapshot.data;
        if (live != null && live != _walletBalance) {
          // schedule update outside build to avoid setState during build
          Future.microtask(() {
            if (mounted) setState(() => _walletBalance = live);
          });
        }
        final balance =
            live?.availableBalance ?? _walletBalance?.availableBalance ?? 0.0;

        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppTheme.accentColor.withValues(alpha: 0.3),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.accentColor.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.account_balance_wallet,
                      color: AppTheme.accentColor,
                      size: 24,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.successColor.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppTheme.successColor.withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      'Available',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppTheme.successColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                '₦${NumberFormat('#,##0').format(balance)}',
                style: Theme.of(context).textTheme.displayMedium?.copyWith(
                  color: AppColors.darkBackground,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Available for Payout',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.darkBackground.withOpacity(0.7),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed:
                      balance > 0 && !_isWithdrawing
                          ? _initiateWithdrawal
                          : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.darkBackground,
                    foregroundColor: AppTheme.accentColor,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                    disabledBackgroundColor: AppTheme.textTertiary,
                  ),
                  child:
                      _isWithdrawing
                          ? const SizedBox(
                            height: 24,
                            width: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                AppTheme.accentColor,
                              ),
                            ),
                          )
                          : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.account_balance_wallet,
                                size: 20,
                                color: AppTheme.accentColor,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Withdraw Now',
                                style: Theme.of(
                                  context,
                                ).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.accentColor,
                                ),
                              ),
                            ],
                          ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPayoutControls() {
    final schedule = _walletSettings?.payoutSchedule ?? PayoutSchedule.instant;
    String scheduleText = 'Instant Payouts Only';
    IconData scheduleIcon = Icons.flash_on;

    switch (schedule) {
      case PayoutSchedule.daily:
        scheduleText = 'Daily Payouts';
        scheduleIcon = Icons.calendar_today;
        break;
      case PayoutSchedule.weekly:
        final day = _walletSettings?.weeklyDay ?? 5; // Default to Friday
        final dayNames = [
          '',
          'Monday',
          'Tuesday',
          'Wednesday',
          'Thursday',
          'Friday',
          'Saturday',
          'Sunday',
        ];
        scheduleText = 'Weekly on ${dayNames[day]}';
        scheduleIcon = Icons.calendar_view_week;
        break;
      case PayoutSchedule.monthly:
        final day = _walletSettings?.monthlyDay ?? 1;
        scheduleText = 'Monthly on ${day}${_getDaySuffix(day)}';
        scheduleIcon = Icons.calendar_month;
        break;
      default:
        break;
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.textTertiary.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.infoColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(scheduleIcon, color: AppTheme.infoColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Payout Schedule',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      scheduleText,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          // Add scheduled payout status
          if (schedule != PayoutSchedule.instant) ...[
            const SizedBox(height: 16),
            const Divider(color: AppTheme.textTertiary),
            const SizedBox(height: 16),
            _buildScheduledPayoutStatus(),
          ],
        ],
      ),
    );
  }

  Widget _buildScheduledPayoutStatus() {
    return FutureBuilder<Map<String, dynamic>>(
      future: WalletService.getScheduledPayoutStatus(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.errorColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppTheme.errorColor.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.error_outline, color: AppTheme.errorColor, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Unable to check payout status',
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: AppTheme.errorColor),
                  ),
                ),
              ],
            ),
          );
        }

        final status = snapshot.data!;
        final nextPayoutDate = status['nextPayoutDate'] as DateTime?;
        final hasBalance = status['hasBalance'] as bool;
        final hasBankAccount = status['hasBankAccount'] as bool;
        final shouldProcess = status['shouldProcess'] as bool;
        final minimumAmount = status['minimumAmount'] as double;
        final availableBalance = status['availableBalance'] as double;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.schedule, color: AppTheme.warningColor, size: 16),
                const SizedBox(width: 8),
                Text(
                  'Auto Payout Status',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Next payout date
            if (nextPayoutDate != null) ...[
              Row(
                children: [
                  Icon(
                    Icons.calendar_today,
                    color: AppTheme.infoColor,
                    size: 14,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Next payout: ${DateFormat('MMM dd, yyyy').format(nextPayoutDate)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],

            // Balance status
            Row(
              children: [
                Icon(
                  hasBalance ? Icons.check_circle : Icons.warning,
                  color:
                      hasBalance
                          ? AppTheme.successColor
                          : AppTheme.warningColor,
                  size: 14,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    hasBalance
                        ? 'Balance sufficient (₦${NumberFormat('#,##0').format(availableBalance)})'
                        : 'Minimum ₦${NumberFormat('#,##0').format(minimumAmount)} required (₦${NumberFormat('#,##0').format(availableBalance)} available)',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color:
                          hasBalance
                              ? AppTheme.successColor
                              : AppTheme.warningColor,
                    ),
                  ),
                ),
              ],
            ),

            // Bank account status
            Row(
              children: [
                Icon(
                  hasBankAccount ? Icons.check_circle : Icons.error,
                  color:
                      hasBankAccount
                          ? AppTheme.successColor
                          : AppTheme.errorColor,
                  size: 14,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    hasBankAccount
                        ? 'Bank account verified'
                        : 'Bank account required for auto payout',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color:
                          hasBankAccount
                              ? AppTheme.successColor
                              : AppTheme.errorColor,
                    ),
                  ),
                ),
              ],
            ),

            // Ready status
            if (hasBalance && hasBankAccount) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color:
                      shouldProcess
                          ? AppTheme.successColor.withValues(alpha: 0.2)
                          : AppTheme.infoColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color:
                        shouldProcess
                            ? AppTheme.successColor.withValues(alpha: 0.3)
                            : AppTheme.infoColor.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      shouldProcess ? Icons.flash_on : Icons.schedule,
                      color:
                          shouldProcess
                              ? AppTheme.successColor
                              : AppTheme.infoColor,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        shouldProcess
                            ? 'Auto payout ready for today!'
                            : 'Auto payout will process on schedule',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color:
                              shouldProcess
                                  ? AppTheme.successColor
                                  : AppTheme.infoColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildBankAccountSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.textTertiary.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.successColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.account_balance,
                  color: AppTheme.successColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Your Payout Account',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (_bankAccounts.isNotEmpty) ...[
            ListView.separated(
              shrinkWrap: true,
              physics: NeverScrollableScrollPhysics(),
              itemCount: _bankAccounts.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final bank = _bankAccounts[index];
                final isDefault = _defaultBankAccount?.id == bank.id;
                return InkWell(
                  onTap: () async {
                    if (!isDefault) {
                      try {
                        await WalletService.setDefaultBankAccount(bank.id);
                        await _loadWalletData();
                        _showSuccessSnackBar('Default bank account updated');
                      } catch (e) {
                        _showErrorSnackBar('Failed to set default: $e');
                      }
                    }
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color:
                          isDefault
                              ? AppTheme.surfaceColor
                              : AppTheme.cardColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color:
                            isDefault
                                ? AppTheme.successColor.withValues(alpha: 0.5)
                                : AppTheme.textTertiary.withValues(alpha: 0.2),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isDefault
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked,
                          color:
                              isDefault
                                  ? AppTheme.successColor
                                  : AppTheme.textTertiary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                bank.bankName,
                                style: Theme.of(
                                  context,
                                ).textTheme.titleSmall?.copyWith(
                                  color: AppTheme.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${bank.maskedAccountNumber} - ${bank.accountName}',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: AppTheme.textSecondary),
                              ),
                              if (isDefault)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4.0),
                                  child: Text(
                                    'Default',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.labelSmall?.copyWith(
                                      color: AppTheme.successColor,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.edit, color: AppTheme.accentColor),
                          onPressed: () => _showAddBankAccountDialog(),
                          tooltip: 'Edit bank account',
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _showAddBankAccountDialog(),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add Bank Account'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.accentColor,
                  side: BorderSide(color: AppTheme.accentColor),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ] else ...[
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppTheme.textTertiary.withValues(alpha: 0.3),
                  width: 1,
                  style: BorderStyle.solid,
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.account_balance_outlined,
                    color: AppTheme.textTertiary,
                    size: 32,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'No bank account added',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Add a bank account to receive payouts',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.textTertiary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _showAddBankAccountDialog(),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add Bank Account'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.accentColor,
                  foregroundColor: AppTheme.primaryColor,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTransactionHistory() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.textTertiary.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.warningColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.history,
                    color: AppTheme.warningColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Transaction History',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: AppTheme.textTertiary.withValues(alpha: 0.2),
                ),
              ),
            ),
            child: TabBar(
              controller: _tabController,
              indicatorColor: AppTheme.accentColor,
              labelColor: AppTheme.textPrimary,
              unselectedLabelColor: AppTheme.textTertiary,
              indicatorWeight: 3,
              tabs: const [Tab(text: 'Earnings'), Tab(text: 'Payouts')],
            ),
          ),
          SizedBox(
            height: 400,
            child: TabBarView(
              controller: _tabController,
              children: [_buildEarningsTab(), _buildPayoutsTab()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEarningsTab() {
    return StreamBuilder<List<WalletTransaction>>(
      stream: WalletService.getEarningsHistory(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, color: AppTheme.errorColor, size: 48),
                const SizedBox(height: 16),
                Text(
                  'Error loading earnings',
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(color: AppTheme.errorColor),
                ),
              ],
            ),
          );
        }

        if (!snapshot.hasData) {
          return Center(
            child: CircularProgressIndicator(color: AppTheme.accentColor),
          );
        }

        final earnings = snapshot.data!;

        if (earnings.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.trending_up_outlined,
                  color: AppTheme.textTertiary,
                  size: 48,
                ),
                const SizedBox(height: 16),
                Text(
                  'No earnings yet',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Your earnings will appear here',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textTertiary,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: earnings.length,
          itemBuilder: (context, index) {
            final earning = earnings[index];
            return _buildTransactionItem(earning);
          },
        );
      },
    );
  }

  Widget _buildPayoutsTab() {
    return StreamBuilder<List<WalletTransaction>>(
      stream: WalletService.getPayoutsHistory(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, color: AppTheme.errorColor, size: 48),
                const SizedBox(height: 16),
                Text(
                  'Error loading payouts',
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(color: AppTheme.errorColor),
                ),
              ],
            ),
          );
        }

        if (!snapshot.hasData) {
          return Center(
            child: CircularProgressIndicator(color: AppTheme.accentColor),
          );
        }

        final payouts = snapshot.data!;

        if (payouts.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.account_balance_wallet_outlined,
                  color: AppTheme.textTertiary,
                  size: 48,
                ),
                const SizedBox(height: 16),
                Text(
                  'No payouts yet',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Your payout history will appear here',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textTertiary,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: payouts.length,
          itemBuilder: (context, index) {
            final payout = payouts[index];
            return _buildTransactionItem(payout);
          },
        );
      },
    );
  }

  Widget _buildTransactionItem(WalletTransaction transaction) {
    final isEarning = transaction.transactionType == 'earning';
    final amountColor =
        isEarning ? AppTheme.successColor : AppTheme.warningColor;
    final amountPrefix = isEarning ? '+' : '-';
    final icon = isEarning ? Icons.trending_up : Icons.account_balance_wallet;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppTheme.textTertiary.withValues(alpha: 0.1),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: amountColor.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: amountColor, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaction.orderDetails,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  DateFormat(
                    'MMM dd, yyyy • HH:mm',
                  ).format(transaction.timestamp),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
                if (transaction.status != null) ...[
                  const SizedBox(height: 8),
                  _buildStatusChip(transaction.status!),
                ],
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$amountPrefix ₦${NumberFormat('#,##0').format(transaction.amount)}',
                style: TextStyle(
                  color: amountColor,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (transaction.transactionId != null) ...[
                const SizedBox(height: 4),
                Text(
                  'ID: ${transaction.transactionId!.substring(0, 8)}...',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppTheme.textTertiary,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip(PayoutStatus status) {
    Color color;
    String text;
    IconData icon;

    switch (status) {
      case PayoutStatus.processing:
        color = AppTheme.warningColor;
        text = 'Processing';
        icon = Icons.schedule;
        break;
      case PayoutStatus.completed:
        color = AppTheme.successColor;
        text = 'Completed';
        icon = Icons.check_circle;
        break;
      case PayoutStatus.failed:
        color = AppTheme.errorColor;
        text = 'Failed';
        icon = Icons.error;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  void _showAddBankAccountDialog() {
    showDialog(
      context: context,
      builder: (context) => const AddBankAccountDialog(),
    ).then((_) => _loadWalletData());
  }

  String _getDaySuffix(int day) {
    if (day >= 11 && day <= 13) return 'th';
    switch (day % 10) {
      case 1:
        return 'st';
      case 2:
        return 'nd';
      case 3:
        return 'rd';
      default:
        return 'th';
    }
  }
}

class AddBankAccountDialog extends StatefulWidget {
  const AddBankAccountDialog({super.key});

  @override
  State<AddBankAccountDialog> createState() => _AddBankAccountDialogState();
}

class _AddBankAccountDialogState extends State<AddBankAccountDialog> {
  final _formKey = GlobalKey<FormState>();
  final _accountNumberController = TextEditingController();
  final _accountNameController = TextEditingController();
  String? _selectedBankCode;
  String? _selectedBankName;
  List<Map<String, dynamic>> _banks = [];
  bool _isLoading = false;
  bool _isVerifying = false;

  @override
  void initState() {
    super.initState();
    _loadBanks();
  }

  @override
  void dispose() {
    _accountNumberController.dispose();
    _accountNameController.dispose();
    super.dispose();
  }

  Future<void> _loadBanks() async {
    setState(() => _isLoading = true);

    try {
      final result = await WalletService.getBanksList();
      if (result['success']) {
        setState(() {
          _banks = List<Map<String, dynamic>>.from(result['banks']);
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
        _showErrorSnackBar(result['message'] ?? 'Failed to load banks');
      }
    } catch (e) {
      setState(() => _isLoading = false);
      _showErrorSnackBar('Error: $e');
    }
  }

  Future<void> _verifyAccount() async {
    if (_selectedBankCode == null || _accountNumberController.text.isEmpty) {
      _showErrorSnackBar('Please select a bank and enter account number');
      return;
    }

    setState(() => _isVerifying = true);

    try {
      final result = await WalletService.verifyBankAccount(
        accountNumber: _accountNumberController.text,
        bankCode: _selectedBankCode!,
      );

      if (result['success']) {
        setState(() {
          _accountNameController.text = result['account_name'];
          _isVerifying = false;
        });
        _showSuccessSnackBar('Account verified successfully!');
      } else {
        setState(() => _isVerifying = false);
        _showErrorSnackBar(result['message'] ?? 'Failed to verify account');
      }
    } catch (e) {
      setState(() => _isVerifying = false);
      _showErrorSnackBar('Error: $e');
    }
  }

  Future<void> _saveBankAccount() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      await WalletService.saveBankAccount(
        accountNumber: _accountNumberController.text,
        accountName: _accountNameController.text,
        bankCode: _selectedBankCode!,
        bankName: _selectedBankName!,
      );

      _showSuccessSnackBar('Bank account saved successfully!');
      Navigator.of(context).pop();
    } catch (e) {
      _showErrorSnackBar('Error: $e');
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.errorColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.successColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Get screen size for responsiveness
    final size = MediaQuery.of(context).size;
    final isCompact = size.width < 360;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: EdgeInsets.symmetric(
        horizontal: isCompact ? 16 : 24,
        vertical: 24,
      ),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 450),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 30,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Add Bank Account',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(Icons.close, color: AppTheme.textSecondary),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        splashRadius: 24,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Link your bank account to receive payouts securely.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 24),

                  if (_isLoading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppTheme.accentColor,
                        ),
                      ),
                    )
                  else ...[
                    // Dropdown
                    Container(
                      decoration: BoxDecoration(
                        color: AppTheme.cardColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: context.dividerColor),
                      ),
                      child: DropdownButtonFormField<String>(
                        value: _selectedBankCode,
                        isExpanded: true,
                        icon: Icon(
                          Icons.keyboard_arrow_down,
                          color: AppTheme.textSecondary,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Select Bank',
                          labelStyle: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 14,
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                        ),
                        dropdownColor: AppTheme.surfaceColor,
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 16,
                        ),
                        items:
                            _banks.map((bank) {
                              return DropdownMenuItem<String>(
                                value: bank['code'] as String,
                                child: Text(
                                  bank['name'] as String,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedBankCode = value;
                            _selectedBankName =
                                _banks.firstWhere(
                                  (bank) => bank['code'] == value,
                                )['name'];
                            // Reset name if bank changes so user must re-verify
                            _accountNameController.clear();
                          });
                        },
                        validator:
                            (value) =>
                                value == null ? 'Please select a bank' : null,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Account Number with Embedded Verify Button
                    Container(
                      decoration: BoxDecoration(
                        color: AppTheme.cardColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: context.dividerColor),
                      ),
                      child: TextFormField(
                        controller: _accountNumberController,
                        onChanged: (_) {
                          // Clear verified name if user changes account number
                          if (_accountNameController.text.isNotEmpty) {
                            setState(() {
                              _accountNameController.clear();
                            });
                          }
                        },
                        decoration: InputDecoration(
                          labelText: 'Account Number',
                          labelStyle: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 14,
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          suffixIcon: Padding(
                            padding: const EdgeInsets.only(right: 8.0),
                            child: TextButton(
                              onPressed:
                                  _isVerifying || _selectedBankCode == null
                                      ? null
                                      : _verifyAccount,
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child:
                                  _isVerifying
                                      ? const SizedBox(
                                        height: 16,
                                        width: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppTheme.accentColor,
                                        ),
                                      )
                                      : Text(
                                        _accountNameController.text.isNotEmpty
                                            ? 'Verified'
                                            : 'Verify',
                                        style: TextStyle(
                                          color:
                                              _accountNameController
                                                      .text
                                                      .isNotEmpty
                                                  ? AppTheme.successColor
                                                  : AppTheme.accentColor,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                            ),
                          ),
                        ),
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 16,
                          letterSpacing: 1.2,
                        ),
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter account number';
                          }
                          if (value.length < 10) {
                            return 'Account number must be 10 digits';
                          }
                          return null;
                        },
                      ),
                    ),

                    // Account Name Field (Only shows if there's text/verified)
                    if (_accountNameController.text.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppTheme.successColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppTheme.successColor.withOpacity(0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.check_circle,
                              color: AppTheme.successColor,
                              size: 22,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Verified Account Name',
                                    style: TextStyle(
                                      color: AppTheme.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _accountNameController.text,
                                    style: TextStyle(
                                      color: AppTheme.textPrimary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 32),

                    // Actions
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(context).pop(),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              side: BorderSide(color: context.dividerColor),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              'Cancel',
                              style: TextStyle(
                                color: AppTheme.textPrimary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton(
                            onPressed:
                                _accountNameController.text.isEmpty
                                    ? null
                                    : _saveBankAccount,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.accentColor,
                              foregroundColor: AppTheme.primaryColor,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              disabledBackgroundColor: AppTheme.cardColor,
                              disabledForegroundColor: AppTheme.textTertiary,
                            ),
                            child: const Text(
                              'Save Account',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
