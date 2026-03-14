import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme/app_theme.dart';

// --- Partner Privacy Policy Screen Widget ---
class PartnerPrivacyPolicyScreen extends StatefulWidget {
  const PartnerPrivacyPolicyScreen({super.key});

  @override
  State<PartnerPrivacyPolicyScreen> createState() =>
      _PartnerPrivacyPolicyScreenState();
}

class _PartnerPrivacyPolicyScreenState extends State<PartnerPrivacyPolicyScreen>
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
          'Privacy Policy',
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
                  _buildPolicySection(
                    title: '1. Information We Collect from Partners',
                    content:
                        'We collect information you provide directly to us when you create a partner account, list a vehicle, or communicate with us. This includes your name, contact information, company details, vehicle information, and financial details for payouts.',
                  ),
                  _buildPolicySection(
                    title: '2. How We Use Your Information',
                    content:
                        'Your information is used to operate, maintain, and improve our services. This includes facilitating bookings, processing payments and payouts, verifying your identity and vehicle details, and communicating with you about your account and our services.',
                  ),
                  _buildPolicySection(
                    title: '3. Information Sharing and Disclosure',
                    content:
                        'We may share your information with customers to facilitate bookings. This includes your name (or company name), vehicle details, and rating. Your financial information is never shared with customers. We do not sell your personal information to third parties.',
                  ),
                  _buildPolicySection(
                    title: '4. Data Security',
                    content:
                        'We implement security measures designed to protect your information from unauthorized access, alteration, disclosure, or destruction. We use secure servers and encryption to protect your data, particularly sensitive information like payment details.',
                  ),
                  _buildPolicySection(
                    title: '5. Your Rights and Choices',
                    content:
                        'You may review, update, or delete the information in your partner account at any time by logging into your account settings. You can also contact us directly to request access to or deletion of your personal data.',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Helper widget to build each section of the policy for consistent styling
  Widget _buildPolicySection({required String title, required String content}) {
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
