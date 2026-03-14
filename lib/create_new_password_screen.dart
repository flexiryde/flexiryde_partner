// ignore_for_file: use_build_context_synchronously

import 'signin_screeen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme/app_theme.dart';
import 'theme/app_widgets.dart';

/// Premium Create New Password Screen
///
/// Features:
/// - Clean, minimal design
/// - Password strength indicator
/// - Matching validation with visual feedback
/// - Responsive layout for tablets
/// - Full light/dark mode support
class PartnerCreateNewPasswordScreen extends StatefulWidget {
  const PartnerCreateNewPasswordScreen({super.key});

  @override
  State<PartnerCreateNewPasswordScreen> createState() =>
      _PartnerCreateNewPasswordScreenState();
}

class _PartnerCreateNewPasswordScreenState
    extends State<PartnerCreateNewPasswordScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false;

  // Password strength
  int _passwordStrength = 0;
  String _passwordStrengthText = '';
  Color _passwordStrengthColor = AppColors.error;

  // Animations
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _passwordController.addListener(_checkPasswordStrength);
  }

  void _initializeAnimations() {
    _animationController = AnimationController(
      duration: AppDurations.pageTransition,
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.2, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    _animationController.forward();
  }

  void _checkPasswordStrength() {
    final password = _passwordController.text;
    int strength = 0;

    if (password.length >= 8) strength++;
    if (password.contains(RegExp(r'[A-Z]'))) strength++;
    if (password.contains(RegExp(r'[a-z]'))) strength++;
    if (password.contains(RegExp(r'[0-9]'))) strength++;
    if (password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) strength++;

    setState(() {
      _passwordStrength = strength;
      if (strength <= 1) {
        _passwordStrengthText = 'Weak';
        _passwordStrengthColor = AppColors.error;
      } else if (strength <= 2) {
        _passwordStrengthText = 'Fair';
        _passwordStrengthColor = AppColors.warning;
      } else if (strength <= 3) {
        _passwordStrengthText = 'Good';
        _passwordStrengthColor = AppColors.info;
      } else {
        _passwordStrengthText = 'Strong';
        _passwordStrengthColor = AppColors.success;
      }
    });
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _updatePassword() async {
    if (!_formKey.currentState!.validate()) return;

    HapticFeedback.mediumImpact();
    setState(() => _isLoading = true);

    // Simulate API call
    await Future.delayed(const Duration(seconds: 1));

    if (!mounted) return;
    setState(() => _isLoading = false);

    _showSuccessSnackBar('Password updated successfully!');

    // Navigate to sign in
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const SignInScreen()),
      (route) => false,
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
        margin: EdgeInsets.all(AppSpacing.md),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final isTablet = AppResponsive.isTablet(context);
    final isDesktop = AppResponsive.isDesktop(context);

    SystemChrome.setSystemUIOverlayStyle(
      isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
    );

    return Scaffold(
      backgroundColor: context.backgroundColor,
      body: Stack(
        children: [
          _buildBackground(isDark),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (isTablet || isDesktop) {
                  return _buildTabletLayout(constraints, isDark);
                }
                return _buildMobileLayout(isDark);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackground(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors:
              isDark
                  ? [
                    const Color(0xFF0A0A0A),
                    AppColors.darkBackground,
                    const Color(0xFF0D0D0D),
                  ]
                  : [
                    AppColors.lightBackground,
                    Colors.white,
                    const Color(0xFFF5F5F5),
                  ],
        ),
      ),
    );
  }

  Widget _buildMobileLayout(bool isDark) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              pinned: true,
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
                'Create Password',
                style: context.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              centerTitle: true,
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: _buildFormContent(isDark),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabletLayout(BoxConstraints constraints, bool isDark) {
    return Column(
      children: [
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              IconButton(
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
              SizedBox(width: AppSpacing.sm),
              Text(
                'Create Password',
                style: context.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.lg,
              ),
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: AppResponsive.formMaxWidth(context),
                    ),
                    child: Container(
                      padding: EdgeInsets.all(AppSpacing.xl),
                      decoration: BoxDecoration(
                        color:
                            isDark
                                ? AppColors.darkSurface
                                : AppColors.lightSurface,
                        borderRadius: AppRadius.xlAll,
                        boxShadow: AppShadows.lg(isDark),
                        border: Border.all(
                          color: context.dividerColor.withOpacity(0.5),
                          width: 1,
                        ),
                      ),
                      child: _buildFormContent(isDark),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFormContent(bool isDark) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(height: AppSpacing.xl),
          // Icon
          Container(
            padding: EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.primaryDark],
              ),
              borderRadius: AppRadius.xlAll,
              boxShadow: AppShadows.softGlow(AppColors.primary),
            ),
            child: Icon(
              Icons.lock_rounded,
              color: Colors.black,
              size: AppIconSize.xl,
            ),
          ),
          SizedBox(height: AppSpacing.lg),
          // Title
          Text(
            'Create New Password',
            style: context.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: AppSpacing.sm),
          // Description
          Text(
            'Your new password must be different from your previous password.',
            style: context.textTheme.bodyLarge?.copyWith(
              color: context.textSecondary,
              height: 1.6,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: AppSpacing.xxl),
          // New Password Field
          AppTextField(
            label: 'New Password',
            hint: 'Enter new password',
            controller: _passwordController,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.next,
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: context.textTertiary,
                size: AppIconSize.sm,
              ),
              onPressed: () {
                HapticFeedback.selectionClick();
                setState(() => _obscurePassword = !_obscurePassword);
              },
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter a password';
              }
              if (value.length < 8) {
                return 'Password must be at least 8 characters';
              }
              return null;
            },
          ),
          // Password Strength Indicator
          if (_passwordController.text.isNotEmpty) ...[
            SizedBox(height: AppSpacing.sm),
            _buildPasswordStrengthIndicator(),
          ],
          SizedBox(height: AppSpacing.md),
          // Confirm Password Field
          AppTextField(
            label: 'Confirm Password',
            hint: 'Re-enter new password',
            controller: _confirmPasswordController,
            obscureText: _obscureConfirmPassword,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _updatePassword(),
            suffixIcon: IconButton(
              icon: Icon(
                _obscureConfirmPassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: context.textTertiary,
                size: AppIconSize.sm,
              ),
              onPressed: () {
                HapticFeedback.selectionClick();
                setState(
                  () => _obscureConfirmPassword = !_obscureConfirmPassword,
                );
              },
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please confirm your password';
              }
              if (value != _passwordController.text) {
                return 'Passwords do not match';
              }
              return null;
            },
          ),
          SizedBox(height: AppSpacing.xxl),
          // Update Button
          AppButton.primary(
            text: 'Update Password',
            onPressed: _isLoading ? null : _updatePassword,
            isLoading: _isLoading,
            icon: Icons.check_rounded,
          ),
          SizedBox(height: AppSpacing.lg),
          // Password Requirements
          _buildPasswordRequirements(),
          SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  Widget _buildPasswordStrengthIndicator() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: AppRadius.fullAll,
                child: LinearProgressIndicator(
                  value: _passwordStrength / 5,
                  backgroundColor: context.dividerColor,
                  valueColor: AlwaysStoppedAnimation(_passwordStrengthColor),
                  minHeight: 4,
                ),
              ),
            ),
            SizedBox(width: AppSpacing.sm),
            Text(
              _passwordStrengthText,
              style: context.textTheme.labelSmall?.copyWith(
                color: _passwordStrengthColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPasswordRequirements() {
    final password = _passwordController.text;
    final requirements = [
      {'text': 'At least 8 characters', 'met': password.length >= 8},
      {'text': 'Uppercase letter', 'met': password.contains(RegExp(r'[A-Z]'))},
      {'text': 'Lowercase letter', 'met': password.contains(RegExp(r'[a-z]'))},
      {'text': 'Number', 'met': password.contains(RegExp(r'[0-9]'))},
      {
        'text': 'Special character',
        'met': password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]')),
      },
    ];

    return Container(
      padding: EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.cardColor.withOpacity(0.5),
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: context.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Password Requirements',
            style: context.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: context.textSecondary,
            ),
          ),
          SizedBox(height: AppSpacing.sm),
          for (final req in requirements)
            Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.xxs),
              child: Row(
                children: [
                  Icon(
                    req['met'] as bool
                        ? Icons.check_circle_rounded
                        : Icons.circle_outlined,
                    size: AppIconSize.xs,
                    color:
                        req['met'] as bool
                            ? AppColors.success
                            : context.textTertiary,
                  ),
                  SizedBox(width: AppSpacing.sm),
                  Text(
                    req['text'] as String,
                    style: context.textTheme.bodySmall?.copyWith(
                      color:
                          req['met'] as bool
                              ? context.textPrimary
                              : context.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
