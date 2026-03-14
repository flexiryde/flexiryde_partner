// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../theme/app_widgets.dart';
import 'onboarding_controller.dart';
import 'onboarding_verification_screen.dart';

/// Step 3: Company Information Screen (only shown for company accounts)
class OnboardingCompanyInfoScreen extends StatefulWidget {
  final OnboardingController controller;

  const OnboardingCompanyInfoScreen({
    super.key,
    required this.controller,
  });

  @override
  State<OnboardingCompanyInfoScreen> createState() =>
      _OnboardingCompanyInfoScreenState();
}

class _OnboardingCompanyInfoScreenState
    extends State<OnboardingCompanyInfoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _companyNameController = TextEditingController();
  final _registrationNumberController = TextEditingController();
  final _taxIdController = TextEditingController();
  final _companyAddressController = TextEditingController();
  final _companyPhoneController = TextEditingController();
  final _companyEmailController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Load existing data if available
    final data = widget.controller.data;
    _companyNameController.text = data.companyName ?? '';
    _registrationNumberController.text = data.registrationNumber ?? '';
    _taxIdController.text = data.taxId ?? '';
    _companyAddressController.text = data.companyAddress ?? '';
    _companyPhoneController.text = data.companyPhone ?? '';
    _companyEmailController.text = data.companyEmail ?? '';
  }

  @override
  void dispose() {
    _companyNameController.dispose();
    _registrationNumberController.dispose();
    _taxIdController.dispose();
    _companyAddressController.dispose();
    _companyPhoneController.dispose();
    _companyEmailController.dispose();
    super.dispose();
  }

  void _continue() {
    if (!_formKey.currentState!.validate()) return;

    // Update controller with form data
    widget.controller.updateCompanyInfo(
      companyName: _companyNameController.text.trim(),
      registrationNumber: _registrationNumberController.text.trim(),
      taxId: _taxIdController.text.trim(),
      companyAddress: _companyAddressController.text.trim(),
      companyPhone: _companyPhoneController.text.trim(),
      companyEmail: _companyEmailController.text.trim(),
    );

    HapticFeedback.mediumImpact();

    // Navigate to verification screen
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            OnboardingVerificationScreen(controller: widget.controller),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(1.0, 0.0),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            )),
            child: child,
          );
        },
        transitionDuration: AppDurations.pageTransition,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;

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
          'Company Information',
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
                  final isActive = step == 3;
                  final isCompleted = step < 3;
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

            // Form content
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Company Details',
                        style: context.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: AppSpacing.sm),
                      Text(
                        'Please provide your company registration details',
                        style: context.textTheme.bodyMedium?.copyWith(
                          color: context.textSecondary,
                        ),
                      ),
                      SizedBox(height: AppSpacing.xl),

                      // Company Name
                      AppTextField(
                        label: 'Company Name',
                        hint: 'Enter company name',
                        controller: _companyNameController,
                        textInputAction: TextInputAction.next,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Required';
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: AppSpacing.lg),

                      // Registration Number
                      AppTextField(
                        label: 'Registration Number',
                        hint: 'Enter registration number',
                        controller: _registrationNumberController,
                        textInputAction: TextInputAction.next,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Required';
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: AppSpacing.lg),

                      // Tax ID / VAT Number
                      AppTextField(
                        label: 'Tax ID / VAT Number',
                        hint: 'Enter tax identification number',
                        controller: _taxIdController,
                        textInputAction: TextInputAction.next,
                        keyboardType: TextInputType.text,
                      ),
                      SizedBox(height: AppSpacing.lg),

                      // Company Address
                      AppTextField(
                        label: 'Company Address',
                        hint: 'Enter full company address',
                        controller: _companyAddressController,
                        textInputAction: TextInputAction.next,
                        maxLines: 2,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Required';
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: AppSpacing.lg),

                      // Company Phone
                      AppTextField(
                        label: 'Company Phone',
                        hint: '+1 (555) 000-0000',
                        controller: _companyPhoneController,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                      ),
                      SizedBox(height: AppSpacing.lg),

                      // Company Email
                      AppTextField(
                        label: 'Company Email',
                        hint: 'company@example.com',
                        controller: _companyEmailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.done,
                        validator: (value) {
                          if (value != null &&
                              value.isNotEmpty &&
                              (!value.contains('@') || !value.contains('.'))) {
                            return 'Please enter a valid email';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Continue Button
            Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: AppButton.primary(
                text: 'Continue',
                onPressed: _continue,
                icon: Icons.arrow_forward_rounded,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
