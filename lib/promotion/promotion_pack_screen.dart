import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'payment_summary_bottom_sheet.dart';
import 'payment_success_screen.dart';
import 'promotion_insights_screen.dart';
import 'services/promotion_service.dart';
import '../main.dart';

// Add enum for terms type
enum FlexiRydePromoteTermsType { program, payment }

// Replica of PartnerPrivacyPolicyScreen for terms
class FlexiRydePromoteTermsScreen extends StatefulWidget {
  final String title;
  final FlexiRydePromoteTermsType contentType;
  const FlexiRydePromoteTermsScreen({
    super.key,
    required this.title,
    required this.contentType,
  });

  @override
  State<FlexiRydePromoteTermsScreen> createState() =>
      _FlexiRydePromoteTermsScreenState();
}

class _FlexiRydePromoteTermsScreenState
    extends State<FlexiRydePromoteTermsScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 700),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.10),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        toolbarHeight: 80.0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: AppTheme.textPrimary,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          widget.title,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: Container(
              padding: const EdgeInsets.fromLTRB(24.0, 24.0, 24.0, 40.0),
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(24.0),
                  topRight: Radius.circular(24.0),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: _buildTermsSections(context),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildTermsSections(BuildContext context) {
    if (widget.contentType == FlexiRydePromoteTermsType.program) {
      return [
        _buildSection(
          context,
          'FlexiRyde Promote Program Overview',
          'This section describes the FlexiRyde Promote Program, including eligibility, benefits, and obligations. (Replace with real content.)',
        ),
        _buildSection(
          context,
          'Eligibility and Participation',
          'Partners must comply with all FlexiRyde policies and local laws. (Replace with real content.)',
        ),
        _buildSection(
          context,
          'Program Benefits',
          'Promoted cars receive increased visibility and analytics. (Replace with real content.)',
        ),
      ];
    } else {
      return [
        _buildSection(
          context,
          'Payment Terms',
          'This section covers payment processing, refunds, and billing cycles. (Replace with real content.)',
        ),
        _buildSection(
          context,
          'Advertising Policy',
          'All promotions must comply with FlexiRyde’s advertising standards. (Replace with real content.)',
        ),
        _buildSection(
          context,
          'Dispute Resolution',
          'For payment or advertising disputes, contact support. (Replace with real content.)',
        ),
      ];
    }
  }

  Widget _buildSection(BuildContext context, String title, String content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: AppTheme.accentColor,
          ),
        ),
        const SizedBox(height: 8.0),
        Text(
          content,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: AppTheme.textSecondary,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 24.0),
      ],
    );
  }
}

class PromotionPackScreen extends StatefulWidget {
  final Map<String, dynamic> carData;
  const PromotionPackScreen({super.key, required this.carData});

  @override
  State<PromotionPackScreen> createState() => _PromotionPackScreenState();
}

class _PromotionPackScreenState extends State<PromotionPackScreen> {
  int _selectedIndex = 0;
  bool _isPaying = false;

  // Promotion packages
  final List<Map<String, dynamic>> _packages = [
    {
      'name': 'Top Promo (7 Days)',
      'duration': '7 Days',
      'price': 3500.0,
      'normalPrice': 3500.0,
      'discount': 0,
      'badge': '',
      'benefits': ['Top of Search', '10× more views'],
    },
    {
      'name': 'Top Promo (30 Days)',
      'duration': '30 Days',
      'price': 10500.0,
      'normalPrice': 14000.0,
      'discount': 25,
      'badge': '🔥 Most Popular',
      'benefits': ['Top of Search', '10× more views'],
    },
    {
      'name': 'Top Promo (3 Months)',
      'duration': '3 Months (90 Days)',
      'price': 25500.0,
      'normalPrice': 42000.0,
      'discount': 39,
      'badge': '',
      'benefits': ['Top of Search', '10× more views'],
    },
    {
      'name': 'Premium Promo (6 Months)',
      'duration': '6 Months (180 Days)',
      'price': 48000.0,
      'normalPrice': 84000.0,
      'discount': 43,
      'badge': '💎 Best Value',
      'benefits': ['Top of Search', '10× more views'],
    },
    {
      'name': 'Elite Promo (12 Months)',
      'duration': '12 Months (365 Days)',
      'price': 88000.0,
      'normalPrice': 182500.0,
      'discount': 52,
      'badge': '',
      'benefits': ['Top of Search', '10× more views'],
    },
  ];

  // Get plan ID based on selected package index
  String _getPlanId(int index) {
    switch (index) {
      case 0:
        return '7_days';
      case 1:
        return '30_days';
      case 2:
        return '90_days';
      case 3:
        return '180_days';
      case 4:
        return '365_days';
      default:
        return '7_days';
    }
  }

  void _showPaymentSheet() async {
    final pkg = _packages[_selectedIndex];
    final subtotal = pkg['price'] as double;
    final tax = subtotal * 0.075;
    final total = subtotal + tax;
    final parentContext = context; // Save the parent context
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (context) => PaymentSummaryBottomSheet(
            subtotal: subtotal,
            tax: tax,
            total: total,
            onPay: () async {
              Navigator.of(context).pop();
              setState(() => _isPaying = true);
              // Get current user email
              final userEmail = PromotionService.getCurrentUserEmail();
              print('User email for payment: $userEmail');
              if (userEmail == null) {
                scaffoldMessengerKey.currentState?.showSnackBar(
                  const SnackBar(
                    content: Text('Please sign in to continue with payment.'),
                    backgroundColor: Colors.orange,
                  ),
                );
                return;
              }

              // Process payment with webhook verification
              bool paymentInitiated = false;
              String? paymentReference;

              try {
                print(
                  'Processing payment for amount: ₦${total.toStringAsFixed(2)}',
                );

                // Get plan ID based on selected package
                final planId = _getPlanId(_selectedIndex);

                // Get car ID from car data
                final carId =
                    widget.carData['id'] ?? widget.carData['carId'] ?? '';
                if (carId.isEmpty) {
                  throw Exception('Car ID not found');
                }

                paymentInitiated = await PromotionService.instance
                    .processPayment(
                      amount: total,
                      email: userEmail,
                      carId: carId,
                      planId: planId,
                      context: parentContext, // Use parent context here
                    );

                if (paymentInitiated) {
                  // Generate reference to track payment status
                  paymentReference =
                      'PROMO_${DateTime.now().millisecondsSinceEpoch}';
                  print(
                    'Payment initiated successfully. Reference: $paymentReference',
                  );
                }
              } catch (e) {
                print('Payment error: $e');
                paymentInitiated = false;
              }

              setState(() => _isPaying = false);
              if (paymentInitiated) {
                if (!mounted) return;
                Navigator.of(context, rootNavigator: true).pushReplacement(
                  MaterialPageRoute(
                    builder:
                        (context) => PaymentSuccessScreen(
                          onViewInsights: () {
                            Navigator.of(
                              context,
                              rootNavigator: true,
                            ).pushReplacement(
                              MaterialPageRoute(
                                builder:
                                    (context) => PromotionInsightsScreen(
                                      carData: widget.carData,
                                    ),
                              ),
                            );
                          },
                        ),
                  ),
                );
              } else {
                if (!mounted) return;
                scaffoldMessengerKey.currentState?.showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Payment failed. Please check your payment details and try again.',
                    ),
                    backgroundColor: Colors.red,
                    duration: Duration(seconds: 4),
                  ),
                );
              }
            },
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pkg = _packages[_selectedIndex];
    return Scaffold(
      appBar: AppBar(title: const Text('Promote Car')),
      body: Column(
        children: [
          // Car info header
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                // Car image (placeholder)
                Container(
                  width: 80,
                  height: 60,
                  decoration: BoxDecoration(
                    color: AppTheme.cardColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child:
                      widget.carData['imageUrls'] != null &&
                              (widget.carData['imageUrls'] as List).isNotEmpty
                          ? ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(
                              (widget.carData['imageUrls'] as List).first,
                              fit: BoxFit.cover,
                            ),
                          )
                          : Icon(
                            Icons.directions_car,
                            color: AppTheme.textSecondary,
                            size: 32,
                          ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${widget.carData['brand'] ?? ''} ${widget.carData['model'] ?? ''}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        widget.carData['year']?.toString() ?? '',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          // Promotion packages
          Expanded(
            child: ListView.builder(
              itemCount: _packages.length,
              itemBuilder: (context, i) {
                final p = _packages[i];
                final selected = i == _selectedIndex;
                return GestureDetector(
                  onTap: () => setState(() => _selectedIndex = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppTheme.cardColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color:
                            selected
                                ? AppTheme.accentColor
                                : AppTheme.textTertiary.withOpacity(0.2),
                        width: selected ? 2.5 : 1,
                      ),
                      boxShadow:
                          selected
                              ? [
                                BoxShadow(
                                  color: AppTheme.accentColor.withOpacity(0.15),
                                  blurRadius: 16,
                                  offset: const Offset(0, 4),
                                ),
                              ]
                              : [],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    p['name'],
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                  if (p['badge'] != null &&
                                      p['badge'] != '') ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppTheme.accentColor.withOpacity(
                                          0.15,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        p['badge'],
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Text(
                                    '₦${p['price'].toStringAsFixed(0)}',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleLarge?.copyWith(
                                      color: AppTheme.accentColor,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  if (p['discount'] > 0)
                                    Text(
                                      '₦${p['normalPrice'].toStringAsFixed(0)}',
                                      style: const TextStyle(
                                        decoration: TextDecoration.lineThrough,
                                        color: AppTheme.textTertiary,
                                        fontSize: 13,
                                      ),
                                    ),
                                  if (p['discount'] > 0)
                                    Padding(
                                      padding: const EdgeInsets.only(left: 8.0),
                                      child: Text(
                                        '-${p['discount']}%',
                                        style: const TextStyle(
                                          color: Colors.redAccent,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  ...List.generate(
                                    (p['benefits'] as List).length,
                                    (j) => Padding(
                                      padding: const EdgeInsets.only(
                                        right: 12.0,
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.check,
                                            color: AppTheme.successColor,
                                            size: 16,
                                          ),
                                          const SizedBox(width: 2),
                                          Text(
                                            p['benefits'][j],
                                            style:
                                                Theme.of(
                                                  context,
                                                ).textTheme.bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (selected)
                          Icon(
                            Icons.check_circle,
                            color: AppTheme.accentColor,
                            size: 28,
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          // Move the legal disclaimer here, just below the packages
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppTheme.textSecondary),
                children: [
                  const TextSpan(text: 'By continuing, you agree to the '),
                  WidgetSpan(
                    child: GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder:
                                (context) => const FlexiRydePromoteTermsScreen(
                                  title: 'FlexiRyde Promote Program',
                                  contentType:
                                      FlexiRydePromoteTermsType.program,
                                ),
                          ),
                        );
                      },
                      child: Text(
                        'FlexiRyde Promote Program',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.accentColor,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ),
                  const TextSpan(text: ' and the '),
                  WidgetSpan(
                    child: GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder:
                                (context) => const FlexiRydePromoteTermsScreen(
                                  title: 'Payment Terms and Advertising Policy',
                                  contentType:
                                      FlexiRydePromoteTermsType.payment,
                                ),
                          ),
                        );
                      },
                      child: Text(
                        'Payment Terms and Advertising Policy',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.accentColor,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          color: AppTheme.surfaceColor,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '₦${pkg['price'].toStringAsFixed(0)}',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppTheme.accentColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 160,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _isPaying ? null : _showPaymentSheet,
                      style: AppTheme.primaryButtonStyle,
                      icon: const Icon(Icons.payment),
                      label:
                          _isPaying
                              ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                              : const Text('Pay'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
