// ignore_for_file: use_build_context_synchronously

import 'create_new_password_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'theme/app_theme.dart';
import 'theme/app_widgets.dart';

/// Premium OTP Verification Screen
///
/// Features:
/// - Clean, minimal design with numeric keypad styling
/// - Auto-advance between OTP fields
/// - Resend code functionality with countdown
/// - Responsive layout for tablets
/// - Full light/dark mode support
class PartnerVerifyOTPScreen extends StatefulWidget {
  final String email;
  const PartnerVerifyOTPScreen({super.key, required this.email});

  @override
  State<PartnerVerifyOTPScreen> createState() => _PartnerVerifyOTPScreenState();
}

class _PartnerVerifyOTPScreenState extends State<PartnerVerifyOTPScreen>
    with SingleTickerProviderStateMixin {
  // OTP Controllers - 5 digit code
  final List<TextEditingController> _otpControllers = List.generate(
    5,
    (index) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(5, (index) => FocusNode());

  // Animations
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  // Resend countdown
  int _resendCountdown = 30;
  bool _canResend = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _startResendCountdown();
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

  void _startResendCountdown() {
    _resendCountdown = 30;
    _canResend = false;
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return false;
      setState(() {
        _resendCountdown--;
        if (_resendCountdown <= 0) {
          _canResend = true;
        }
      });
      return _resendCountdown > 0;
    });
  }

  @override
  void dispose() {
    for (var controller in _otpControllers) {
      controller.dispose();
    }
    for (var node in _focusNodes) {
      node.dispose();
    }
    _animationController.dispose();
    super.dispose();
  }

  String get _otpCode => _otpControllers.map((c) => c.text).join();

  void _verifyOtp() {
    if (_otpCode.length != 5) {
      _showWarningSnackBar('Please enter the complete 5-digit code');
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() => _isLoading = true);

    // Simulate verification
    Future.delayed(const Duration(seconds: 1), () {
      if (!mounted) return;
      setState(() => _isLoading = false);

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const PartnerCreateNewPasswordScreen(),
        ),
      );
    });
  }

  void _resendCode() {
    if (!_canResend) return;

    HapticFeedback.lightImpact();
    _startResendCountdown();
    _showSuccessSnackBar('A new code has been sent to your email');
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

  void _showWarningSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.warning,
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
                'Verify Code',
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
                'Verify Code',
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
    return Column(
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
            Icons.message_rounded,
            color: Colors.black,
            size: AppIconSize.xl,
          ),
        ),
        SizedBox(height: AppSpacing.lg),
        // Title
        Text(
          'Verification Code',
          style: context.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
        SizedBox(height: AppSpacing.sm),
        // Description
        Text(
          'Enter the 5-digit code sent to:',
          style: context.textTheme.bodyLarge?.copyWith(
            color: context.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
        SizedBox(height: AppSpacing.xs),
        // Email
        Text(
          widget.email,
          style: context.textTheme.titleMedium?.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w600,
          ),
          textAlign: TextAlign.center,
        ),
        SizedBox(height: AppSpacing.xxl),
        // OTP Fields
        _buildOtpFields(isDark),
        SizedBox(height: AppSpacing.xl),
        // Verify Button
        AppButton.primary(
          text: 'Verify',
          onPressed: _isLoading ? null : _verifyOtp,
          isLoading: _isLoading,
          icon: Icons.check_rounded,
        ),
        SizedBox(height: AppSpacing.lg),
        // Resend Code
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              "Didn't receive code? ",
              style: context.textTheme.bodyMedium?.copyWith(
                color: context.textSecondary,
              ),
            ),
            if (_canResend)
              GestureDetector(
                onTap: _resendCode,
                child: Text(
                  'Resend',
                  style: context.textTheme.bodyMedium?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              )
            else
              Text(
                'Resend in ${_resendCountdown}s',
                style: context.textTheme.bodyMedium?.copyWith(
                  color: context.textTertiary,
                ),
              ),
          ],
        ),
        SizedBox(height: AppSpacing.xl),
      ],
    );
  }

  Widget _buildOtpFields(bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: List.generate(5, (index) {
        return AnimatedContainer(
          duration: AppDurations.fast,
          width: 52.w,
          height: 64.h,
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkCard : AppColors.lightCard,
            borderRadius: AppRadius.mdAll,
            border: Border.all(
              color:
                  _focusNodes[index].hasFocus
                      ? AppColors.primary
                      : context.dividerColor,
              width: _focusNodes[index].hasFocus ? 2 : 1,
            ),
            boxShadow:
                _focusNodes[index].hasFocus
                    ? AppShadows.softGlow(AppColors.primary.withOpacity(0.3))
                    : null,
          ),
          child: TextFormField(
            controller: _otpControllers[index],
            focusNode: _focusNodes[index],
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            inputFormatters: [
              LengthLimitingTextInputFormatter(1),
              FilteringTextInputFormatter.digitsOnly,
            ],
            style: context.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: context.textPrimary,
            ),
            decoration: InputDecoration(
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(vertical: AppSpacing.md),
            ),
            onChanged: (value) {
              if (value.length == 1 && index < 4) {
                HapticFeedback.selectionClick();
                FocusScope.of(context).requestFocus(_focusNodes[index + 1]);
              } else if (value.isEmpty && index > 0) {
                FocusScope.of(context).requestFocus(_focusNodes[index - 1]);
              }
              // Auto-verify when all fields are filled
              if (_otpCode.length == 5) {
                _verifyOtp();
              }
            },
          ),
        );
      }),
    );
  }
}
