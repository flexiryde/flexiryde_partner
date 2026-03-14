// ignore_for_file: use_build_context_synchronously

import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'signin_screeen.dart';
import 'theme/app_theme.dart';
import 'theme/app_widgets.dart';

/// Signup Success Screen with Confetti Celebration
///
/// Features:
/// - Fast-motion confetti animation
/// - Success checkmark animation
/// - Navigate to sign in button
/// - Full light/dark mode support
class SignupSuccessScreen extends StatefulWidget {
  const SignupSuccessScreen({super.key});

  @override
  State<SignupSuccessScreen> createState() => _SignupSuccessScreenState();
}

class _SignupSuccessScreenState extends State<SignupSuccessScreen>
    with TickerProviderStateMixin {
  late AnimationController _confettiController;
  late AnimationController _contentController;
  late AnimationController _checkmarkController;

  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _checkmarkAnimation;

  final List<_ConfettiParticle> _confettiParticles = [];
  final int _confettiCount = 100;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _generateConfetti();

    // Trigger haptic feedback for success
    HapticFeedback.heavyImpact();
  }

  void _initializeAnimations() {
    // Confetti animation - fast motion
    _confettiController = AnimationController(
      duration: const Duration(milliseconds: 2500),
      vsync: this,
    );

    // Content fade in
    _contentController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    // Checkmark animation
    _checkmarkController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _contentController, curve: Curves.easeOut),
    );

    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _contentController, curve: Curves.elasticOut),
    );

    _checkmarkAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _checkmarkController, curve: Curves.easeOutBack),
    );

    // Start animations in sequence
    _confettiController.forward();
    Future.delayed(const Duration(milliseconds: 300), () {
      _checkmarkController.forward();
    });
    Future.delayed(const Duration(milliseconds: 500), () {
      _contentController.forward();
    });
  }

  void _generateConfetti() {
    final random = Random();
    final colors = [
      AppColors.primary,
      AppColors.success,
      AppColors.info,
      const Color(0xFFFF6B6B),
      const Color(0xFF4ECDC4),
      const Color(0xFFFFE66D),
      const Color(0xFF95E1D3),
      const Color(0xFFF38181),
    ];

    for (int i = 0; i < _confettiCount; i++) {
      _confettiParticles.add(
        _ConfettiParticle(
          x: random.nextDouble(),
          startY: -0.1 - random.nextDouble() * 0.3,
          size: random.nextDouble() * 8 + 4,
          color: colors[random.nextInt(colors.length)],
          speed: random.nextDouble() * 0.5 + 0.5,
          rotation: random.nextDouble() * 360,
          rotationSpeed: random.nextDouble() * 10 - 5,
          wobble: random.nextDouble() * 0.1,
          wobbleSpeed: random.nextDouble() * 5 + 2,
        ),
      );
    }
  }

  @override
  void dispose() {
    _confettiController.dispose();
    _contentController.dispose();
    _checkmarkController.dispose();
    super.dispose();
  }

  void _navigateToSignIn() {
    HapticFeedback.mediumImpact();
    Navigator.pushAndRemoveUntil(
      context,
      PageRouteBuilder(
        pageBuilder:
            (context, animation, secondaryAnimation) => const SignInScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: AppDurations.pageTransition,
      ),
      (route) => false,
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
      body: Stack(
        children: [
          _buildBackground(isDark),
          // Confetti Layer
          AnimatedBuilder(
            animation: _confettiController,
            builder: (context, child) {
              return CustomPaint(
                painter: _ConfettiPainter(
                  particles: _confettiParticles,
                  progress: _confettiController.value,
                ),
                size: MediaQuery.of(context).size,
              );
            },
          ),
          // Content Layer
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: AppResponsive.screenPadding(context),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: AppResponsive.formMaxWidth(context),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Animated Checkmark
                      AnimatedBuilder(
                        animation: _checkmarkAnimation,
                        builder: (context, child) {
                          return Transform.scale(
                            scale: _checkmarkAnimation.value,
                            child: Container(
                              padding: EdgeInsets.all(AppSpacing.xl),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    AppColors.success,
                                    Color(0xFF00C851),
                                  ],
                                ),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.success.withOpacity(0.4),
                                    blurRadius: 30,
                                    spreadRadius: 5,
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.check_rounded,
                                color: Colors.white,
                                size: AppIconSize.xxl,
                              ),
                            ),
                          );
                        },
                      ),
                      SizedBox(height: AppSpacing.xxl),
                      // Title
                      FadeTransition(
                        opacity: _fadeAnimation,
                        child: ScaleTransition(
                          scale: _scaleAnimation,
                          child: Text(
                            'Congratulations! 🎉',
                            style: context.textTheme.displaySmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                      SizedBox(height: AppSpacing.md),
                      // Subtitle
                      FadeTransition(
                        opacity: _fadeAnimation,
                        child: Text(
                          'Your account has been created successfully!',
                          style: context.textTheme.bodyLarge?.copyWith(
                            color: context.textSecondary,
                            height: 1.5,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      SizedBox(height: AppSpacing.lg),
                      // Info Card
                      FadeTransition(
                        opacity: _fadeAnimation,
                        child: Container(
                          padding: EdgeInsets.all(AppSpacing.lg),
                          decoration: BoxDecoration(
                            color: AppColors.success.withOpacity(0.1),
                            borderRadius: AppRadius.lgAll,
                            border: Border.all(
                              color: AppColors.success.withOpacity(0.3),
                            ),
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.verified_rounded,
                                    color: AppColors.success,
                                    size: AppIconSize.md,
                                  ),
                                  SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      'Email verified successfully',
                                      style: context.textTheme.titleMedium
                                          ?.copyWith(
                                            color: AppColors.success,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: AppSpacing.sm),
                              Text(
                                'You can now sign in to your partner account and start managing your fleet.',
                                style: context.textTheme.bodyMedium?.copyWith(
                                  color: context.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: AppSpacing.xxl),
                      // Sign In Button
                      FadeTransition(
                        opacity: _fadeAnimation,
                        child: AppButton.primary(
                          text: 'Sign In to Your Account',
                          onPressed: _navigateToSignIn,
                          icon: Icons.login_rounded,
                        ),
                      ),
                      SizedBox(height: AppSpacing.xl),
                    ],
                  ),
                ),
              ),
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
}

// Confetti Particle Data
class _ConfettiParticle {
  final double x;
  final double startY;
  final double size;
  final Color color;
  final double speed;
  final double rotation;
  final double rotationSpeed;
  final double wobble;
  final double wobbleSpeed;

  _ConfettiParticle({
    required this.x,
    required this.startY,
    required this.size,
    required this.color,
    required this.speed,
    required this.rotation,
    required this.rotationSpeed,
    required this.wobble,
    required this.wobbleSpeed,
  });
}

// Confetti Painter
class _ConfettiPainter extends CustomPainter {
  final List<_ConfettiParticle> particles;
  final double progress;

  _ConfettiPainter({required this.particles, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    for (final particle in particles) {
      // Calculate position
      final y = particle.startY + (progress * particle.speed * 1.5);
      if (y > 1.2) continue; // Skip particles that have fallen off screen

      final wobbleOffset =
          sin(progress * particle.wobbleSpeed * pi * 2) * particle.wobble;
      final x = particle.x + wobbleOffset;

      final rotation =
          particle.rotation + (progress * particle.rotationSpeed * 360);

      // Calculate opacity (fade out towards end)
      final opacity = progress > 0.8 ? (1 - progress) * 5 : 1.0;

      final paint =
          Paint()
            ..color = particle.color.withOpacity(opacity.clamp(0.0, 1.0))
            ..style = PaintingStyle.fill;

      canvas.save();
      canvas.translate(x * size.width, y * size.height);
      canvas.rotate(rotation * pi / 180);

      // Draw confetti shape (rectangle or circle)
      if (particles.indexOf(particle) % 2 == 0) {
        // Rectangle confetti
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: particle.size,
              height: particle.size * 0.6,
            ),
            const Radius.circular(2),
          ),
          paint,
        );
      } else {
        // Circle confetti
        canvas.drawCircle(Offset.zero, particle.size / 2, paint);
      }

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
