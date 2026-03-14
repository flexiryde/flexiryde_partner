// ignore_for_file: avoid_print, deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'signin_screeen.dart';
import 'theme/app_theme.dart';

/// Premium Onboarding Screen with full-screen background images
///
/// Features:
/// - Full-bleed background images retained
/// - Enhanced gradient overlay for readability
/// - Modern typography with better hierarchy
/// - Refined pill-style page indicators
/// - Premium glass-effect buttons
/// - Smooth parallax animations
/// - Responsive layout adjustments
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

/// Data model for each onboarding page
class _OnboardingPageModel {
  final String imagePath;
  final String title;
  final String description;
  final IconData icon;

  _OnboardingPageModel({
    required this.imagePath,
    required this.title,
    required this.description,
    required this.icon,
  });
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  // Onboarding pages data
  final List<_OnboardingPageModel> _pages = [
    _OnboardingPageModel(
      imagePath: 'assets/images/onboarding/onboarding_image_1.png',
      title: 'Join an Elite Fleet',
      description:
          'List your luxury vehicles and connect with premium clients seeking high-end chauffeur services.',
      icon: Icons.directions_car_rounded,
    ),
    _OnboardingPageModel(
      imagePath: 'assets/images/onboarding/onboarding_image_2.png',
      title: 'Effortless Management',
      description:
          'Manage your car listings, availability, and bookings all in one powerful platform.',
      icon: Icons.dashboard_rounded,
    ),
    _OnboardingPageModel(
      imagePath: 'assets/images/onboarding/onboarding_image_3.png',
      title: "You're in Control",
      description:
          'Set your own prices, define your schedule, and accept bookings that work for you.',
      icon: Icons.tune_rounded,
    ),
    _OnboardingPageModel(
      imagePath: 'assets/images/onboarding/onboarding_image_4.png',
      title: 'Get Verified & Trusted',
      description:
          'Build client trust with verification badges and enjoy premium benefits.',
      icon: Icons.verified_rounded,
    ),
  ];

  final PageController _pageController = PageController();
  int _currentPage = 0;

  // Animation controllers
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late AnimationController _pulseController;

  // Animations
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
  }

  void _initializeAnimations() {
    // Fade animation for content
    _fadeController = AnimationController(
      duration: AppDurations.medium,
      vsync: this,
    );
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _fadeController, curve: Curves.easeOut));

    // Slide animation for content
    _slideController = AnimationController(
      duration: AppDurations.medium,
      vsync: this,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic),
    );

    // Pulse animation for CTA button
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.03).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Start initial animations
    _fadeController.forward();
    _slideController.forward();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _fadeController.dispose();
    _slideController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _onPageChanged(int page) {
    setState(() => _currentPage = page);
    HapticFeedback.selectionClick();

    // Reset and restart animations
    _fadeController.reset();
    _slideController.reset();
    _fadeController.forward();
    _slideController.forward();
  }

  void _onSkip() {
    HapticFeedback.lightImpact();
    if (_currentPage < _pages.length - 1) {
      _pageController.animateToPage(
        _pages.length - 1,
        duration: AppDurations.pageTransition,
        curve: Curves.easeInOutCubic,
      );
    } else {
      _navigateToAuth();
    }
  }

  void _navigateToAuth() {
    HapticFeedback.mediumImpact();
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder:
            (context, animation, secondaryAnimation) => const SignInScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: AppDurations.pageTransition,
      ),
    );
  }

  void _nextPage() {
    HapticFeedback.lightImpact();
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: AppDurations.pageTransition,
        curve: Curves.easeInOutCubic,
      );
    } else {
      _navigateToAuth();
    }
  }

  void _previousPage() {
    HapticFeedback.lightImpact();
    _pageController.previousPage(
      duration: AppDurations.pageTransition,
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );

    return Scaffold(
      body: Stack(
        children: [
          // Background PageView with images
          PageView.builder(
            controller: _pageController,
            itemCount: _pages.length,
            onPageChanged: _onPageChanged,
            itemBuilder: (context, index) => _buildPage(_pages[index], index),
          ),

          // Top bar with progress and skip
          _buildTopBar(),

          // Bottom navigation area
          _buildBottomNavigation(),
        ],
      ),
    );
  }

  Widget _buildPage(_OnboardingPageModel model, int index) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Full-screen background image
        Image.asset(
          model.imagePath,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.primary.withOpacity(0.3),
                    AppColors.darkBackground,
                  ],
                ),
              ),
            );
          },
        ),

        // Gradient overlay for better text readability
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                Colors.black.withOpacity(0.2),
                Colors.black.withOpacity(0.6),
                Colors.black.withOpacity(0.9),
                Colors.black,
              ],
              stops: const [0.0, 0.3, 0.5, 0.7, 1.0],
            ),
          ),
        ),

        // Content
        _buildPageContent(model, index),
      ],
    );
  }

  Widget _buildPageContent(_OnboardingPageModel model, int index) {
    final screenHeight = MediaQuery.of(context).size.height;
    final isShortScreen = screenHeight < 700;

    return Positioned(
      bottom: isShortScreen ? 180.h : 220.h,
      left: AppSpacing.lg,
      right: AppSpacing.lg,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: SlideTransition(
          position: _slideAnimation,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon badge
              _buildIconBadge(model.icon),

              SizedBox(height: AppSpacing.lg),

              // Title
              Text(
                model.title,
                style: TextStyle(
                  fontSize: isShortScreen ? 28.sp : 32.sp,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  height: 1.2,
                  shadows: [
                    Shadow(
                      color: Colors.black.withOpacity(0.5),
                      offset: const Offset(0, 2),
                      blurRadius: 8,
                    ),
                  ],
                ),
              ),

              SizedBox(height: AppSpacing.md),

              // Description
              Text(
                model.description,
                style: TextStyle(
                  fontSize: isShortScreen ? 15.sp : 16.sp,
                  fontWeight: FontWeight.w400,
                  color: Colors.white.withOpacity(0.9),
                  height: 1.6,
                  shadows: [
                    Shadow(
                      color: Colors.black.withOpacity(0.3),
                      offset: const Offset(0, 1),
                      blurRadius: 4,
                    ),
                  ],
                ),
              ),

              SizedBox(height: AppSpacing.lg),

              // Accent line
              Container(
                width: 48.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: AppRadius.fullAll,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.5),
                      blurRadius: 8,
                      spreadRadius: 1,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIconBadge(IconData icon) {
    return Container(
      padding: EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: Colors.white.withOpacity(0.2), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.white.withOpacity(0.1),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Icon(icon, color: Colors.white, size: AppIconSize.lg),
    );
  }

  Widget _buildTopBar() {
    return Positioned(
      top: MediaQuery.of(context).padding.top + AppSpacing.md,
      left: AppSpacing.lg,
      right: AppSpacing.lg,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Progress bar
          _buildProgressBar(),

          // Skip button
          AnimatedOpacity(
            opacity: _currentPage == _pages.length - 1 ? 0.0 : 1.0,
            duration: AppDurations.fast,
            child: _buildSkipButton(),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBar() {
    return Container(
      width: 60.w,
      height: 4.h,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.3),
        borderRadius: AppRadius.fullAll,
      ),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: (_currentPage + 1) / _pages.length,
        child: AnimatedContainer(
          duration: AppDurations.medium,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primary, AppColors.primaryDark],
            ),
            borderRadius: AppRadius.fullAll,
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.5),
                blurRadius: 4,
                spreadRadius: 1,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSkipButton() {
    return GestureDetector(
      onTap: _onSkip,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.3),
          borderRadius: AppRadius.fullAll,
          border: Border.all(color: Colors.white.withOpacity(0.2), width: 1),
        ),
        child: Text(
          'Skip',
          style: TextStyle(
            color: Colors.white,
            fontSize: 14.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavigation() {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.xl,
          AppSpacing.lg,
          MediaQuery.of(context).padding.bottom + AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Page indicators
            _buildPageIndicators(),

            SizedBox(height: AppSpacing.xl),

            // Navigation buttons
            _buildNavigationButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildPageIndicators() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        _pages.length,
        (index) => AnimatedContainer(
          duration: AppDurations.medium,
          margin: EdgeInsets.symmetric(horizontal: 4.w),
          height: 8.h,
          width: _currentPage == index ? 32.w : 8.w,
          decoration: BoxDecoration(
            color:
                _currentPage == index
                    ? AppColors.primary
                    : Colors.white.withOpacity(0.4),
            borderRadius: AppRadius.fullAll,
            boxShadow:
                _currentPage == index
                    ? [
                      BoxShadow(
                        color: AppColors.primary.withOpacity(0.5),
                        blurRadius: 8,
                        spreadRadius: 2,
                      ),
                    ]
                    : null,
          ),
        ),
      ),
    );
  }

  Widget _buildNavigationButtons() {
    return Row(
      children: [
        // Back button
        AnimatedOpacity(
          opacity: _currentPage > 0 ? 1.0 : 0.0,
          duration: AppDurations.fast,
          child: AnimatedContainer(
            duration: AppDurations.fast,
            width: _currentPage > 0 ? 48.w : 0,
            height: 48.h,
            child: _currentPage > 0 ? _buildBackButton() : null,
          ),
        ),

        if (_currentPage > 0) SizedBox(width: AppSpacing.md),

        // Next/Get Started button
        Expanded(child: _buildNextButton()),
      ],
    );
  }

  Widget _buildBackButton() {
    return GestureDetector(
      onTap: _previousPage,
      child: Container(
        width: 48.w,
        height: 48.h,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: AppRadius.mdAll,
          border: Border.all(color: Colors.white.withOpacity(0.2), width: 1),
        ),
        child: Icon(
          Icons.arrow_back_ios_rounded,
          color: Colors.white,
          size: 18.w,
        ),
      ),
    );
  }

  Widget _buildNextButton() {
    final isLastPage = _currentPage == _pages.length - 1;

    return GestureDetector(
      onTap: _nextPage,
      child: ScaleTransition(
        scale: _pulseAnimation,
        child: Container(
          height: 56.h,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primary, AppColors.primaryDark],
            ),
            borderRadius: AppRadius.mdAll,
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.4),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  isLastPage ? 'Get Started' : 'Next',
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
                SizedBox(width: AppSpacing.sm),
                AnimatedRotation(
                  turns: isLastPage ? 0.0 : 0.0,
                  duration: AppDurations.medium,
                  child: Icon(
                    isLastPage
                        ? Icons.arrow_forward_rounded
                        : Icons.arrow_forward_ios_rounded,
                    color: Colors.black,
                    size: 18.w,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
