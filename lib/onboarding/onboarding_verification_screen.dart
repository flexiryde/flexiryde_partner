// ignore_for_file: use_build_context_synchronously

import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../theme/app_theme.dart';
import '../theme/app_widgets.dart';
import 'onboarding_controller.dart';
import 'onboarding_summary_screen.dart';

/// Step 4: Verification Screen
/// Handles email and phone verification
class OnboardingVerificationScreen extends StatefulWidget {
  final OnboardingController controller;

  const OnboardingVerificationScreen({
    super.key,
    required this.controller,
  });

  @override
  State<OnboardingVerificationScreen> createState() =>
      _OnboardingVerificationScreenState();
}

class _OnboardingVerificationScreenState
    extends State<OnboardingVerificationScreen> {
  // Email verification
  final List<TextEditingController> _emailOtpControllers =
      List.generate(6, (index) => TextEditingController());
  final List<FocusNode> _emailFocusNodes =
      List.generate(6, (index) => FocusNode());

  bool _isLoading = false;
  bool _canResendEmail = false;
  int _resendEmailCountdown = 60;
  String? _emailVerificationCode;
  Timer? _emailCountdownTimer;
  bool _emailVerified = false;

  @override
  void initState() {
    super.initState();
    _emailVerified = widget.controller.data.emailVerified;
    _sendEmailVerificationCode();
    _startEmailResendCountdown();
  }

  @override
  void dispose() {
    _emailCountdownTimer?.cancel();
    for (var controller in _emailOtpControllers) {
      controller.dispose();
    }
    for (var node in _emailFocusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  void _startEmailResendCountdown() {
    _resendEmailCountdown = 60;
    _canResendEmail = false;
    _emailCountdownTimer?.cancel();
    _emailCountdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _resendEmailCountdown--;
        if (_resendEmailCountdown <= 0) {
          _canResendEmail = true;
          timer.cancel();
        }
      });
    });
  }

  Future<void> _sendEmailVerificationCode() async {
    final random = Random();
    _emailVerificationCode =
        List.generate(6, (_) => random.nextInt(10)).join();

    try {
      // Store verification code in Firestore (before user account is created)
      // We'll use a temporary document key
      final tempKey = widget.controller.data.email ?? 'temp_${DateTime.now().millisecondsSinceEpoch}';
      
      await FirebaseFirestore.instance
          .collection('email_verifications')
          .doc(tempKey)
          .set({
            'code': _emailVerificationCode,
            'email': widget.controller.data.email,
            'createdAt': FieldValue.serverTimestamp(),
            'expiresAt': DateTime.now().add(const Duration(minutes: 10)),
            'verified': false,
          });

      widget.controller.setEmailVerificationCode(_emailVerificationCode);

      // In production, send via email service
      debugPrint('Email Verification Code: $_emailVerificationCode');

      // Also send Firebase email verification
      // Note: This requires the user account to be created first
      // We'll handle this in the summary screen

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Verification code sent to ${widget.controller.data.email}'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
            margin: EdgeInsets.all(AppSpacing.md),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error sending verification code: $e');
      if (mounted) {
        _showErrorSnackBar('Failed to send verification code. Please try again.');
      }
    }
  }

  String get _enteredEmailCode =>
      _emailOtpControllers.map((c) => c.text).join();

  Future<void> _verifyEmailCode() async {
    if (_enteredEmailCode.length != 6) {
      _showErrorSnackBar('Please enter the complete 6-digit code');
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() => _isLoading = true);

    try {
      final tempKey = widget.controller.data.email ?? 'temp';
      final doc = await FirebaseFirestore.instance
          .collection('email_verifications')
          .doc(tempKey)
          .get();

      if (!doc.exists) {
        _showErrorSnackBar(
          'Verification code expired. Please request a new one.',
        );
        setState(() => _isLoading = false);
        return;
      }

      final storedCode = doc.data()?['code'] as String?;

      if (_enteredEmailCode == storedCode) {
        setState(() => _emailVerified = true);
        widget.controller.setEmailVerified(true);

        // Mark as verified in Firestore
        await FirebaseFirestore.instance
            .collection('email_verifications')
            .doc(tempKey)
            .update({'verified': true});

        _showSuccessSnackBar('Email verified successfully!');
      } else {
        HapticFeedback.heavyImpact();
        _showErrorSnackBar('Invalid verification code. Please try again.');
        for (var controller in _emailOtpControllers) {
          controller.clear();
        }
        _emailFocusNodes[0].requestFocus();
      }
    } catch (e) {
      debugPrint('Verification error: $e');
      _showErrorSnackBar('Verification failed. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _resendEmailCode() {
    if (!_canResendEmail) return;
    HapticFeedback.lightImpact();
    _sendEmailVerificationCode();
    _startEmailResendCountdown();
  }

  void _continue() {
    if (!_emailVerified) {
      _showErrorSnackBar('Please verify your email address');
      return;
    }

    HapticFeedback.mediumImpact();

    // Navigate to summary screen
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            OnboardingSummaryScreen(controller: widget.controller),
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
          'Verify Your Email',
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
                  final isActive = step == 4;
                  final isCompleted = step < 4;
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
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(height: AppSpacing.xl),
                    // Icon
                    Container(
                      padding: EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        color: _emailVerified
                            ? AppColors.success.withOpacity(0.1)
                            : AppColors.primary.withOpacity(0.1),
                        borderRadius: AppRadius.xlAll,
                      ),
                      child: Icon(
                        _emailVerified
                            ? Icons.check_circle
                            : Icons.mark_email_read_rounded,
                        color: _emailVerified
                            ? AppColors.success
                            : AppColors.primary,
                        size: AppIconSize.xl,
                      ),
                    ),
                    SizedBox(height: AppSpacing.lg),
                    // Title
                    Text(
                      _emailVerified
                          ? 'Email Verified!'
                          : 'Verify Your Email',
                      style: context.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: AppSpacing.sm),
                    // Description
                    Text(
                      _emailVerified
                          ? 'Your email has been successfully verified'
                          : 'Enter the 6-digit code sent to:',
                      style: context.textTheme.bodyLarge?.copyWith(
                        color: context.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    if (!_emailVerified) ...[
                      SizedBox(height: AppSpacing.xs),
                      // Email
                      Text(
                        widget.controller.data.email ?? '',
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
                        onPressed: _isLoading ? null : _verifyEmailCode,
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
                          if (_canResendEmail)
                            GestureDetector(
                              onTap: _resendEmailCode,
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
                              'Resend in ${_resendEmailCountdown}s',
                              style: context.textTheme.bodyMedium?.copyWith(
                                color: context.textTertiary,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // Continue Button
            if (_emailVerified)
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
              color: _emailFocusNodes[index].hasFocus
                  ? AppColors.primary
                  : context.dividerColor,
              width: _emailFocusNodes[index].hasFocus ? 2 : 1,
            ),
          ),
          child: TextFormField(
            controller: _emailOtpControllers[index],
            focusNode: _emailFocusNodes[index],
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
                FocusScope.of(context).requestFocus(_emailFocusNodes[index + 1]);
              } else if (value.isEmpty && index > 0) {
                FocusScope.of(context).requestFocus(_emailFocusNodes[index - 1]);
              }
              // Auto-verify when all fields are filled
              if (_enteredEmailCode.length == 6) {
                _verifyEmailCode();
              }
            },
          ),
        );
      }),
    );
  }
}
