// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../theme/app_widgets.dart';
import 'onboarding_controller.dart';
import 'onboarding_personal_info_screen.dart';

/// Step 1: Category Selection Screen
/// Allows users to choose between Individual Partner or Registered Company
class OnboardingCategoryScreen extends StatefulWidget {
  final OnboardingController controller;

  const OnboardingCategoryScreen({super.key, required this.controller});

  @override
  State<OnboardingCategoryScreen> createState() =>
      _OnboardingCategoryScreenState();
}

class _OnboardingCategoryScreenState extends State<OnboardingCategoryScreen> {
  String? _selectedType;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.controller.data.accountType;
  }

  void _selectType(String type) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedType = type;
    });
    widget.controller.setAccountType(type);
  }

  void _continue() {
    if (_selectedType == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please select an account type'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          margin: EdgeInsets.all(AppSpacing.md),
        ),
      );
      return;
    }

    HapticFeedback.mediumImpact();
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder:
            (context, animation, secondaryAnimation) =>
                OnboardingPersonalInfoScreen(controller: widget.controller),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(1.0, 0.0),
              end: Offset.zero,
            ).animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
            ),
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
          'Create Account',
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
                  final isActive = step == 1;
                  final isCompleted = false;
                  return Expanded(
                    child: Container(
                      height: 3,
                      margin: EdgeInsets.only(
                        right: index < 4 ? AppSpacing.xs : 0,
                      ),
                      decoration: BoxDecoration(
                        color:
                            isActive || isCompleted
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
                    SizedBox(height: AppSpacing.xxs),
                    Text(
                      'Choose Account Type',
                      style: context.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: AppSpacing.sm),
                    Text(
                      'Select how you want to register as a partner',
                      style: context.textTheme.bodyLarge?.copyWith(
                        color: context.textSecondary,
                      ),
                    ),
                    SizedBox(height: AppSpacing.xxl),

                    // Individual Partner Card
                    _buildAccountTypeCard(
                      title: 'Individual Partner',
                      description:
                          'Register as an individual partner to list your vehicles',
                      icon: Icons.person_outline,
                      type: 'individual',
                      isSelected: _selectedType == 'individual',
                    ),
                    SizedBox(height: AppSpacing.lg),

                    // Registered Company Card
                    _buildAccountTypeCard(
                      title: 'Registered Company',
                      description:
                          'Register as a company to manage multiple vehicles',
                      icon: Icons.business_outlined,
                      type: 'company',
                      isSelected: _selectedType == 'company',
                    ),
                  ],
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

  Widget _buildAccountTypeCard({
    required String title,
    required String description,
    required IconData icon,
    required String type,
    required bool isSelected,
  }) {
    final isDark = context.isDark;

    return GestureDetector(
      onTap: () => _selectType(type),
      child: AnimatedContainer(
        duration: AppDurations.fast,
        padding: EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : AppColors.lightCard,
          borderRadius: AppRadius.lgAll,
          border: Border.all(
            color: isSelected ? AppColors.primary : context.dividerColor,
            width: isSelected ? 2 : 1,
          ),
          boxShadow:
              isSelected
                  ? [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                  : null,
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color:
                    isSelected
                        ? AppColors.primary.withOpacity(0.1)
                        : context.dividerColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppSpacing.md),
              ),
              child: Icon(
                icon,
                color: isSelected ? AppColors.primary : context.textSecondary,
                size: AppIconSize.lg,
              ),
            ),
            SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: context.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color:
                          isSelected ? AppColors.primary : context.textPrimary,
                    ),
                  ),
                  SizedBox(height: AppSpacing.xs),
                  Text(
                    description,
                    style: context.textTheme.bodyMedium?.copyWith(
                      color: context.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(
                Icons.check_circle,
                color: AppColors.primary,
                size: AppIconSize.md,
              ),
          ],
        ),
      ),
    );
  }
}
