// ignore_for_file: use_build_context_synchronously, deprecated_member_use

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'models/subscription.dart';
import 'services/subscription_service.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'theme/app_theme.dart';

class PartnerSubscriptionScreen extends StatefulWidget {
  const PartnerSubscriptionScreen({super.key});

  @override
  State<PartnerSubscriptionScreen> createState() =>
      _PartnerSubscriptionScreenState();
}

class _PartnerSubscriptionScreenState extends State<PartnerSubscriptionScreen> {
  PartnerSubscription? _currentSubscription;
  bool _isLoading = true;
  bool _isSubscribing = false;

  @override
  void initState() {
    super.initState();
    _loadSubscriptionData();
  }

  Future<void> _loadSubscriptionData() async {
    setState(() => _isLoading = true);

    try {
      final subscription = await SubscriptionService.getCurrentSubscription();
      setState(() {
        _currentSubscription = subscription;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showErrorSnackBar('Error loading subscription data: $e');
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _subscribeToElitePro() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user?.email == null) {
      _showErrorSnackBar('Email not found. Please update your profile.');
      return;
    }

    setState(() => _isSubscribing = true);

    try {
      // Open Paystack payment WebView
      final result = await Navigator.push<Map<String, dynamic>>(
        context,
        MaterialPageRoute(
          builder:
              (context) => PaystackWebView(
                email: user!.email!,
                amount: 12000, // ElitePro monthly price
              ),
        ),
      );

      if (result != null && result['success'] == true) {
        // Activate subscription after payment
        final subResult = await SubscriptionService.createEliteProSubscription(
          cardToken: result['reference'], // Use reference as token for now
          email: user!.email!,
        );
        if (subResult['success']) {
          await _loadSubscriptionData();
          // Show welcome screen
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => const WelcomeToEliteProScreen(),
            ),
          );
        } else {
          _showErrorSnackBar(
            subResult['message'] ?? 'Failed to activate subscription',
          );
        }
      } else {
        _showErrorSnackBar(result?['message'] ?? 'Payment cancelled or failed');
      }
    } catch (e) {
      _showErrorSnackBar('Error: $e');
    } finally {
      setState(() => _isSubscribing = false);
    }
  }

  Future<void> _cancelSubscription() async {
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder:
              (context) => AlertDialog(
                backgroundColor: const Color(0xFF1D1D1D),
                title: const Text(
                  'Cancel Subscription',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                content: const Text(
                  'Are you sure you want to cancel your ElitePro subscription? You will lose access to ElitePro benefits at the end of your current billing period.',
                  style: TextStyle(color: Colors.white70),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: const Text(
                      'Keep Subscription',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Cancel Subscription'),
                  ),
                ],
              ),
        ) ??
        false;

    if (!confirmed) return;

    try {
      final result = await SubscriptionService.cancelSubscription();

      if (result['success']) {
        _showSuccessSnackBar('Subscription cancelled successfully');
        await _loadSubscriptionData();
      } else {
        _showErrorSnackBar(
          result['message'] ?? 'Failed to cancel subscription',
        );
      }
    } catch (e) {
      _showErrorSnackBar('Error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Subscription',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _loadSubscriptionData,
          ),
        ],
      ),
      body:
          _isLoading
              ? const Center(
                child: CircularProgressIndicator(color: Colors.white),
              )
              : SingleChildScrollView(
                child: Column(
                  children: [
                    _buildCurrentStatusCard(),
                    const SizedBox(height: AppTheme.spacingLarge),
                    _buildPlansComparison(),
                    const SizedBox(height: AppTheme.spacingLarge),
                    if (_currentSubscription?.isActive == true)
                      _buildSubscriptionDetails(),
                  ],
                ),
              ),
    );
  }

  Widget _buildCurrentStatusCard() {
    final isElitePro = _currentSubscription?.isElitePro == true;
    final isActive = _currentSubscription?.isActive == true;

    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors:
              isElitePro
                  ? [const Color(0xFFFFD700), const Color(0xFFFFA500)]
                  : [const Color(0xFF2C2C2C), const Color(0xFF1D1D1D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(
            isElitePro ? Icons.star : Icons.person,
            size: AppTheme.iconLarge,
            color: isElitePro ? Colors.black : Colors.white,
          ),
          const SizedBox(height: AppTheme.spacingSmall),
          Text(
            isElitePro ? 'ElitePro Partner' : 'Standard Partner',
            style: TextStyle(
              color: isElitePro ? Colors.black : Colors.white,
              fontSize: Theme.of(context).textTheme.displaySmall?.fontSize,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppTheme.spacingSmall),
          Text(
            isActive ? 'Active Subscription' : 'No Active Subscription',
            style: TextStyle(
              color: isElitePro ? Colors.black87 : Colors.white70,
              fontSize: Theme.of(context).textTheme.bodyLarge?.fontSize,
            ),
          ),
          if (isElitePro && isActive) ...[
            const SizedBox(height: AppTheme.spacingSmall),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${CommissionRate.elitePro.value * 100}% Commission Rate',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPlansComparison() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Choose Your Plan',
            style: TextStyle(
              color: Colors.white,
              fontSize: Theme.of(context).textTheme.headlineSmall?.fontSize,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppTheme.spacingSmall),
          ...SubscriptionService.subscriptionPlans.map(
            (plan) => _buildPlanCard(plan),
          ),
        ],
      ),
    );
  }

  Widget _buildPlanCard(SubscriptionPlan plan) {
    final isCurrentPlan =
        _currentSubscription?.tier == plan.tier &&
        _currentSubscription?.isActive == true;
    final isElitePro = plan.tier == SubscriptionTier.elitePro;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF1D1D1D),
        borderRadius: BorderRadius.circular(16),
        border:
            isCurrentPlan
                ? Border.all(color: Colors.green, width: 2)
                : isElitePro && plan.isPopular
                ? Border.all(color: const Color(0xFFFFD700), width: 2)
                : null,
      ),
      child: Column(
        children: [
          if (isElitePro && plan.isPopular)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: const BoxDecoration(
                color: Color(0xFFFFD700),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(14),
                  topRight: Radius.circular(14),
                ),
              ),
              child: const Text(
                'MOST POPULAR',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      plan.name,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize:
                            Theme.of(context).textTheme.headlineSmall?.fontSize,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (isCurrentPlan)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'CURRENT',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppTheme.spacingSmall),
                Text(
                  plan.description,
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: Theme.of(context).textTheme.bodySmall?.fontSize,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingMedium),
                Row(
                  children: [
                    Text(
                      plan.monthlyPrice > 0
                          ? '₦${NumberFormat('#,##0').format(plan.monthlyPrice)}/month'
                          : 'Free',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize:
                            Theme.of(
                              context,
                            ).textTheme.headlineMedium?.fontSize,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: AppTheme.spacingSmall),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey[800],
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${(plan.commissionRate * 100).toInt()}% Commission',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize:
                              Theme.of(context).textTheme.bodySmall?.fontSize,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.spacingLarge),
                ...plan.benefits.map(
                  (benefit) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle,
                          color:
                              isElitePro
                                  ? const Color(0xFFFFD700)
                                  : Colors.green,
                          size: AppTheme.iconSmall,
                        ),
                        const SizedBox(width: AppTheme.spacingSmall),
                        Expanded(
                          child: Text(
                            benefit,
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize:
                                  Theme.of(
                                    context,
                                  ).textTheme.bodySmall?.fontSize,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppTheme.spacingLarge),
                if (!isCurrentPlan)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isElitePro ? _subscribeToElitePro : null,
                      style: AppTheme.primaryButtonStyle,
                      child:
                          _isSubscribing
                              ? SizedBox(
                                height: AppTheme.loaderSize,
                                width: AppTheme.loaderSize,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.black,
                                  ),
                                ),
                              )
                              : Text(
                                isElitePro ? 'Subscribe Now' : 'Current Plan',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                    ),
                  ),
                if (isCurrentPlan && isElitePro)
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: _cancelSubscription,
                      style: AppTheme.outlineButtonStyle,
                      child: const Text(
                        'Cancel Subscription',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubscriptionDetails() {
    if (_currentSubscription == null) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1D1D1D),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Subscription Details',
            style: TextStyle(
              color: Colors.white,
              fontSize: Theme.of(context).textTheme.headlineMedium?.fontSize,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppTheme.spacingSmall),
          _buildDetailRow(
            'Status',
            _currentSubscription!.status
                .toString()
                .split('.')
                .last
                .toUpperCase(),
          ),
          _buildDetailRow(
            'Start Date',
            DateFormat('MMM d, yyyy').format(_currentSubscription!.startDate),
          ),
          _buildDetailRow(
            'Next Billing',
            DateFormat(
              'MMM d, yyyy',
            ).format(_currentSubscription!.nextBillingDate),
          ),
          _buildDetailRow(
            'Monthly Amount',
            '₦${NumberFormat('#,##0').format(_currentSubscription!.monthlyAmount)}',
          ),
          if (_currentSubscription!.cancelledAt != null)
            _buildDetailRow(
              'Cancelled',
              DateFormat(
                'MMM d, yyyy',
              ).format(_currentSubscription!.cancelledAt!),
            ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white70,
              fontSize: Theme.of(context).textTheme.bodySmall?.fontSize,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: Colors.white,
              fontSize: Theme.of(context).textTheme.bodyLarge?.fontSize,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class PaystackWebView extends StatefulWidget {
  final String email;
  final int amount;
  const PaystackWebView({super.key, required this.email, required this.amount});

  @override
  State<PaystackWebView> createState() => _PaystackWebViewState();
}

class _PaystackWebViewState extends State<PaystackWebView> {
  late final WebViewController _controller;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _controller =
        WebViewController()
          ..setJavaScriptMode(JavaScriptMode.unrestricted)
          ..setNavigationDelegate(
            NavigationDelegate(
              onPageFinished: (_) => setState(() => _loading = false),
              onNavigationRequest: (request) {
                if (request.url.contains('payment-success')) {
                  // Extract reference from URL
                  final uri = Uri.parse(request.url);
                  final ref = uri.queryParameters['reference'] ?? '';
                  Navigator.of(
                    context,
                  ).pop({'success': true, 'reference': ref});
                  return NavigationDecision.prevent;
                } else if (request.url.contains('payment-cancel')) {
                  Navigator.of(
                    context,
                  ).pop({'success': false, 'message': 'Payment cancelled'});
                  return NavigationDecision.prevent;
                }
                return NavigationDecision.navigate;
              },
            ),
          );
    _loadPaystackPage();
  }

  void _loadPaystackPage() {
    final publicKey =
        'pk_test_1e8eb7371d864d64848007e77d33d48c8efe24ca'; // TODO: Replace with production key
    final ref = DateTime.now().millisecondsSinceEpoch.toString();
    final url =
        Uri.dataFromString('''
      <html>
        <head>
          <script src="https://js.paystack.co/v1/inline.js"></script>
        </head>
        <body onload="payWithPaystack()">
          <script>
            function payWithPaystack() {
              var handler = PaystackPop.setup({
                key: '$publicKey',
                email: '${widget.email}',
                amount: ${widget.amount * 100},
                currency: 'NGN',
                ref: '$ref',
                callback: function(response) {
                  window.location.href = 'https://eliteschauffeur.com/payment-success?reference=' + response.reference;
                },
                onClose: function() {
                  window.location.href = 'https://eliteschauffeur.com/payment-cancel';
                }
              });
              handler.openIframe();
            }
          </script>
        </body>
      </html>
    ''', mimeType: 'text/html').toString();
    _controller.loadRequest(Uri.parse(url));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pay with Paystack'),
        backgroundColor: Colors.black,
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_loading) const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }
}

class WelcomeToEliteProScreen extends StatelessWidget {
  const WelcomeToEliteProScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.verified,
              color: Color(0xFFFFD700),
              size: AppTheme.iconLarge,
            ),
            const SizedBox(height: AppTheme.spacingSmall),
            Text(
              'Welcome to ElitePro Partner!',
              style: TextStyle(
                color: Colors.white,
                fontSize: Theme.of(context).textTheme.headlineMedium?.fontSize,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingSmall),
            Text(
              'You have unlocked premium features and benefits.\nEnjoy your ElitePro experience!',
              style: TextStyle(
                color: Colors.white70,
                fontSize: Theme.of(context).textTheme.bodyLarge?.fontSize,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingLarge),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: AppTheme.primaryButtonStyle,
              child: const Text(
                'Continue',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
