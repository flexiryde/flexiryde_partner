// ignore_for_file: use_build_context_synchronously

import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'signup_success_screen.dart';
import 'theme/app_theme.dart';
import 'theme/app_widgets.dart';

/// Email Verification Screen
///
/// Features:
/// - 6-digit PIN code input
/// - Auto-advance between fields
/// - Resend code with countdown
/// - Firebase email verification
/// - Full light/dark mode support
class EmailVerificationScreen extends StatefulWidget {
  final String email;
  final String firstName;
  final String lastName;
  final String phone;
  final String? country;
  final String? state;
  final String city;
  final UserCredential userCredential;

  const EmailVerificationScreen({
    super.key,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.phone,
    this.country,
    this.state,
    required this.city,
    required this.userCredential,
  });

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen>
    with SingleTickerProviderStateMixin {
  // 6-digit OTP controllers
  final List<TextEditingController> _otpControllers = List.generate(
    6,
    (index) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(6, (index) => FocusNode());

  // Animations
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  // State
  bool _isLoading = false;
  bool _canResend = false;
  int _resendCountdown = 60;
  String? _verificationCode;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _sendVerificationCode();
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
    _resendCountdown = 60;
    _canResend = false;
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _resendCountdown--;
        if (_resendCountdown <= 0) {
          _canResend = true;
          timer.cancel();
        }
      });
    });
  }

  Future<void> _sendVerificationCode() async {
    // Generate a 6-digit code
    final random = Random();
    _verificationCode = List.generate(6, (_) => random.nextInt(10)).join();

    try {
      // Store verification code in Firestore with expiry
      await FirebaseFirestore.instance
          .collection('email_verifications')
          .doc(widget.userCredential.user!.uid)
          .set({
            'code': _verificationCode,
            'email': widget.email,
            'createdAt': FieldValue.serverTimestamp(),
            'expiresAt': DateTime.now().add(const Duration(minutes: 10)),
            'verified': false,
          });

      // In production, you would send this via email using Cloud Functions
      // For now, we'll show it in a debug message
      debugPrint('Verification Code: $_verificationCode');

      // You can also send verification email via Firebase
      await widget.userCredential.user?.sendEmailVerification();

      _showSuccessSnackBar('Verification code sent to ${widget.email}');
    } catch (e) {
      debugPrint('Error sending verification code: $e');
      _showErrorSnackBar('Failed to send verification code. Please try again.');
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    for (var controller in _otpControllers) {
      controller.dispose();
    }
    for (var node in _focusNodes) {
      node.dispose();
    }
    _animationController.dispose();
    super.dispose();
  }

  String get _enteredCode => _otpControllers.map((c) => c.text).join();

  Future<void> _verifyCode() async {
    if (_enteredCode.length != 6) {
      _showErrorSnackBar('Please enter the complete 6-digit code');
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() => _isLoading = true);

    try {
      // Check the code against Firestore
      final doc =
          await FirebaseFirestore.instance
              .collection('email_verifications')
              .doc(widget.userCredential.user!.uid)
              .get();

      if (!doc.exists) {
        _showErrorSnackBar(
          'Verification code expired. Please request a new one.',
        );
        setState(() => _isLoading = false);
        return;
      }

      final storedCode = doc.data()?['code'] as String?;

      if (_enteredCode == storedCode) {
        // Mark as verified
        await FirebaseFirestore.instance
            .collection('email_verifications')
            .doc(widget.userCredential.user!.uid)
            .update({'verified': true});

        // Create partner document in Firestore
        await FirebaseFirestore.instance
            .collection('partners')
            .doc(widget.userCredential.user!.uid)
            .set({
              'firstName': widget.firstName,
              'lastName': widget.lastName,
              'email': widget.email,
              'phone': widget.phone,
              'country': widget.country ?? '',
              'state': widget.state ?? '',
              'city': widget.city,
              'accountType': 'individual',
              'companyName': '',
              'address': '',
              'avatarUrl': widget.userCredential.user!.photoURL,
              'rating': 0.0,
              'isVerified': true,
              'emailVerified': true,
              'createdAt': FieldValue.serverTimestamp(),
            });

        // Navigate to success screen
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder:
                (context, animation, secondaryAnimation) =>
                    const SignupSuccessScreen(),
            transitionsBuilder: (
              context,
              animation,
              secondaryAnimation,
              child,
            ) {
              return FadeTransition(opacity: animation, child: child);
            },
            transitionDuration: AppDurations.pageTransition,
          ),
        );
      } else {
        HapticFeedback.heavyImpact();
        _showErrorSnackBar('Invalid verification code. Please try again.');
        // Clear the fields
        for (var controller in _otpControllers) {
          controller.clear();
        }
        _focusNodes[0].requestFocus();
      }
    } catch (e) {
      debugPrint('Verification error: $e');
      _showErrorSnackBar('Verification failed. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _resendCode() {
    if (!_canResend) return;
    HapticFeedback.lightImpact();
    _sendVerificationCode();
    _startResendCountdown();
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
      color: isDark ? AppColors.darkBackground : AppColors.lightBackground,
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
                'Verify Email',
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
                'Verify Email',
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
            Icons.mark_email_read_rounded,
            color: Colors.black,
            size: AppIconSize.xl,
          ),
        ),
        SizedBox(height: AppSpacing.lg),
        // Title
        Text(
          'Verify Your Email',
          style: context.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
        SizedBox(height: AppSpacing.sm),
        // Description
        Text(
          'Enter the 6-digit code sent to:',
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
          text: 'Verify Email',
          onPressed: _isLoading ? null : _verifyCode,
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
        SizedBox(height: AppSpacing.md),
        // Debug hint (remove in production)
        Container(
          padding: EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.info.withOpacity(0.1),
            borderRadius: AppRadius.mdAll,
            border: Border.all(color: AppColors.info.withOpacity(0.3)),
          ),
          child: Row(
            children: [
              Icon(
                Icons.info_outline,
                color: AppColors.info,
                size: AppIconSize.sm,
              ),
              SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Check your email for the verification code. Also check spam folder.',
                  style: context.textTheme.bodySmall?.copyWith(
                    color: AppColors.info,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: AppSpacing.xl),
      ],
    );
  }

  Widget _buildOtpFields(bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: List.generate(6, (index) {
        return AnimatedContainer(
          duration: AppDurations.fast,
          width: 48.w,
          height: 56.h,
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
            style: context.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: context.textPrimary,
            ),
            decoration: InputDecoration(
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
            ),
            onChanged: (value) {
              if (value.length == 1 && index < 5) {
                HapticFeedback.selectionClick();
                FocusScope.of(context).requestFocus(_focusNodes[index + 1]);
              } else if (value.isEmpty && index > 0) {
                FocusScope.of(context).requestFocus(_focusNodes[index - 1]);
              }
              // Auto-verify when all fields are filled
              if (_enteredCode.length == 6) {
                _verifyCode();
              }
            },
          ),
        );
      }),
    );
  }
}
