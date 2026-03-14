// ignore_for_file: use_build_context_synchronously

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../theme/app_theme.dart';
import '../theme/app_widgets.dart';
import '../signup_success_screen.dart';
import 'onboarding_controller.dart';

/// Step 5: Summary & Completion Screen
/// Reviews all information and creates the account
class OnboardingSummaryScreen extends StatefulWidget {
  final OnboardingController controller;

  const OnboardingSummaryScreen({
    super.key,
    required this.controller,
  });

  @override
  State<OnboardingSummaryScreen> createState() =>
      _OnboardingSummaryScreenState();
}

class _OnboardingSummaryScreenState extends State<OnboardingSummaryScreen> {
  bool _isLoading = false;
  bool _agreeToTerms = false;

  Future<void> _createAccount() async {
    if (!_agreeToTerms) {
      _showErrorSnackBar('Please agree to the terms and conditions');
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() => _isLoading = true);

    try {
      final data = widget.controller.data;

      // Create Firebase Auth account
      final userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: data.email!,
            password: data.password!,
          );

      // Update user profile
      await userCredential.user?.updateDisplayName(
        '${data.firstName} ${data.lastName}',
      );

      // Send email verification
      await userCredential.user?.sendEmailVerification();

      // Create partner document in Firestore
      final partnerData = data.toFirestore();
      partnerData.addAll({
        'avatarUrl': userCredential.user?.photoURL,
        'rating': 0.0,
        'isVerified': false,
        'emailVerified': true,
        'phoneVerified': data.phoneVerified,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await FirebaseFirestore.instance
          .collection('partners')
          .doc(userCredential.user!.uid)
          .set(partnerData);

      // Mark email verification as complete in Firestore
      final tempKey = data.email ?? 'temp';
      await FirebaseFirestore.instance
          .collection('email_verifications')
          .doc(tempKey)
          .update({'verified': true});

      // Navigate to success screen
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) =>
                const SignupSuccessScreen(),
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              return FadeTransition(opacity: animation, child: child);
            },
            transitionDuration: AppDurations.pageTransition,
          ),
          (route) => false,
        );
      }
    } on FirebaseAuthException catch (e) {
      String errorMessage = 'An error occurred during sign up';

      switch (e.code) {
        case 'email-already-in-use':
          errorMessage =
              'This email is already registered. Please try signing in.';
          break;
        case 'weak-password':
          errorMessage =
              'Password is too weak. Please choose a stronger password.';
          break;
        case 'invalid-email':
          errorMessage = 'Please enter a valid email address.';
          break;
        default:
          errorMessage = e.message ?? errorMessage;
      }

      _showErrorSnackBar(errorMessage);
    } catch (e) {
      _showErrorSnackBar('Error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showErrorSnackBar(String message) {
    HapticFeedback.heavyImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
        margin: EdgeInsets.all(AppSpacing.md),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final data = widget.controller.data;

    SystemChrome.setSystemUIOverlayStyle(
      isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
    );

    return Scaffold(
      backgroundColor: context.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_rounded,
            color: context.textPrimary,
            size: AppIconSize.sm,
          ),
          onPressed: () {
            HapticFeedback.lightImpact();
            Navigator.pop(context);
          },
        ),
        title: Text(
          'Review & Complete',
          style: context.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Progress indicator
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: List.generate(5, (index) {
                  final step = index + 1;
                  final isActive = step == 5;
                  final isCompleted = step < 5;
                  return Expanded(
                    child: Container(
                      height: 3,
                      margin: EdgeInsets.only(
                        right: index < 4 ? AppSpacing.xs : 0,
                      ),
                      decoration: BoxDecoration(
                        color: isActive || isCompleted
                            ? AppColors.primary
                            : context.dividerColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  );
                }),
              ),
            ),

            // Content
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Review Your Information',
                      style: context.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: AppSpacing.sm),
                    Text(
                      'Please review your details before creating your account',
                      style: context.textTheme.bodyLarge?.copyWith(
                        color: context.textSecondary,
                      ),
                    ),
                    SizedBox(height: AppSpacing.xl),

                    // Personal Information Section
                    _buildSection(
                      title: 'Personal Information',
                      icon: Icons.person_outline,
                      children: [
                        _buildInfoRow('First Name', data.firstName ?? ''),
                        _buildInfoRow('Last Name', data.lastName ?? ''),
                        _buildInfoRow('Email', data.email ?? ''),
                        _buildInfoRow('Phone', data.phone ?? ''),
                        _buildInfoRow('Country', data.country ?? ''),
                        _buildInfoRow('State', data.state ?? ''),
                        _buildInfoRow('City', data.city ?? ''),
                      ],
                    ),
                    SizedBox(height: AppSpacing.lg),

                    // Company Information Section (if applicable)
                    if (data.accountType == 'company')
                      _buildSection(
                        title: 'Company Information',
                        icon: Icons.business_outlined,
                        children: [
                          _buildInfoRow('Company Name', data.companyName ?? ''),
                          _buildInfoRow(
                            'Registration Number',
                            data.registrationNumber ?? '',
                          ),
                          if (data.taxId != null && data.taxId!.isNotEmpty)
                            _buildInfoRow('Tax ID', data.taxId ?? ''),
                          _buildInfoRow('Address', data.companyAddress ?? ''),
                          if (data.companyPhone != null &&
                              data.companyPhone!.isNotEmpty)
                            _buildInfoRow('Company Phone', data.companyPhone ?? ''),
                          if (data.companyEmail != null &&
                              data.companyEmail!.isNotEmpty)
                            _buildInfoRow('Company Email', data.companyEmail ?? ''),
                        ],
                      ),

                    if (data.accountType == 'company')
                      SizedBox(height: AppSpacing.lg),

                    // Account Type
                    _buildSection(
                      title: 'Account Type',
                      icon: Icons.account_circle_outlined,
                      children: [
                        _buildInfoRow(
                          'Type',
                          data.accountType == 'company'
                              ? 'Registered Company'
                              : 'Individual Partner',
                        ),
                      ],
                    ),
                    SizedBox(height: AppSpacing.xl),

                    // Terms checkbox
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 24.w,
                          height: 24.w,
                          child: Checkbox(
                            value: _agreeToTerms,
                            onChanged: (value) {
                              HapticFeedback.selectionClick();
                              setState(() => _agreeToTerms = value ?? false);
                            },
                            activeColor: AppColors.primary,
                            checkColor: Colors.black,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                        SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _agreeToTerms = !_agreeToTerms);
                            },
                            child: RichText(
                              text: TextSpan(
                                style: context.textTheme.bodyMedium?.copyWith(
                                  color: context.textSecondary,
                                ),
                                children: [
                                  const TextSpan(text: 'I agree to the '),
                                  TextSpan(
                                    text: 'Terms & Conditions',
                                    style: TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const TextSpan(text: ' and '),
                                  TextSpan(
                                    text: 'Privacy Policy',
                                    style: TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Create Account Button
            Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: AppButton.primary(
                text: 'Create Account',
                onPressed: _isLoading ? null : _createAccount,
                isLoading: _isLoading,
                icon: Icons.check_rounded,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      padding: EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: context.isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: context.dividerColor, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary, size: AppIconSize.md),
              SizedBox(width: AppSpacing.sm),
              Text(
                title,
                style: context.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          SizedBox(height: AppSpacing.md),
          ...children,
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: context.textTheme.bodyMedium?.copyWith(
                color: context.textSecondary,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value.isEmpty ? 'Not provided' : value,
              style: context.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}
