import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme/app_theme.dart';

// --- Partner Terms & Conditions Screen Widget ---
class PartnerTermsAndConditionsScreen extends StatefulWidget {
  const PartnerTermsAndConditionsScreen({super.key});

  @override
  State<PartnerTermsAndConditionsScreen> createState() =>
      _PartnerTermsAndConditionsScreenState();
}

class _PartnerTermsAndConditionsScreenState
    extends State<PartnerTermsAndConditionsScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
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
          'Terms & Conditions',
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
                children: [
                  // You can replace this placeholder text with your actual terms.
                  _buildSection(
                    title: '1. Account Registration & Responsibilities',
                    content:
                        'By creating an account, you agree to provide accurate and complete information about yourself and your vehicles. You are responsible for maintaining the confidentiality of your account password and for all activities that occur under your account.',
                  ),
                  _buildSection(
                    title: '2. Vehicle & Service Standards',
                    content:
                        'All vehicles listed on the FlexiRyde platform must meet our quality and safety standards. You agree to maintain your vehicles in excellent condition and ensure all chauffeurs are licensed, professional, and adhere to our code of conduct.',
                  ),
                  _buildSection(
                    title: '3. Bookings and Payments',
                    content:
                        'You will receive booking requests through the app. All payments from customers will be processed through our designated payment gateway. Payouts of your earnings, minus our service commission, will be made on a regular schedule to your designated withdrawal method.',
                  ),
                  _buildSection(
                    title: '4. Commission & Fees',
                    content:
                        'FlexiRyde charges a commission fee on the total value of each completed booking. This fee covers platform use, marketing, and payment processing. The current commission rate will be displayed in your partner dashboard.',
                  ),
                  _buildSection(
                    title: '5. Limitation of Liability',
                    content:
                        'FlexiRyde is a platform connecting partners with customers. We are not liable for any incidents, damages, or disputes that occur during a booking. Partners are responsible for their own insurance and for ensuring a safe and reliable service.',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Helper widget to build each section for consistent styling
  Widget _buildSection({required String title, required String content}) {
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
            height: 1.5, // Line spacing for readability
          ),
        ),
        const SizedBox(height: 24.0),
      ],
    );
  }
}
