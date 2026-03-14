// ignore_for_file: use_build_context_synchronously, avoid_print

import 'forget_password_screen.dart';
import 'home_screen.dart';
import 'onboarding/onboarding_controller.dart';
import 'onboarding/onboarding_category_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'driver/driver_home_screen.dart';
import 'theme/app_theme.dart';
import 'theme/app_widgets.dart';

/// Premium Sign In Screen
///
/// Features:
/// - Clean, minimal auth form inspired by Uber
/// - Subtle gradient background
/// - Centered form container with glass effect
/// - Modern input fields with floating labels
/// - Premium button with micro-interactions
/// - Responsive tablet/desktop layout
/// - Full light/dark mode support
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailFocusNode = FocusNode();
  final _passwordFocusNode = FocusNode();

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _isDriverLogin = false;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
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

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    _animationController.dispose();
    super.dispose();
  }

  void _togglePasswordVisibility() {
    HapticFeedback.selectionClick();
    setState(() => _obscurePassword = !_obscurePassword);
  }

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) return;

    HapticFeedback.mediumImpact();
    setState(() => _isLoading = true);

    try {
      final userCred = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      final uid = userCred.user!.uid;

      // Determine role based on selected tab
      if (_isDriverLogin) {
        // Check if user is a driver
        final driverDoc =
            await FirebaseFirestore.instance
                .collection('drivers')
                .doc(uid)
                .get();
        if (!driverDoc.exists || driverDoc.data()?['isActive'] == false) {
          await FirebaseAuth.instance.signOut();
          _showErrorSnackBar(
            'Account not found or inactive. Please contact your Fleet Manager.',
          );
          setState(() => _isLoading = false);
          return;
        }

        Navigator.pushAndRemoveUntil(
          context,
          PageRouteBuilder(
            pageBuilder:
                (context, animation, secondaryAnimation) =>
                    const DriverHomeScreen(),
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
          (route) => false,
        );
      } else {
        // Check if user is a partner
        final partnerDoc =
            await FirebaseFirestore.instance
                .collection('partners')
                .doc(uid)
                .get();
        if (!partnerDoc.exists) {
          await FirebaseAuth.instance.signOut();
          _showErrorSnackBar('Partner account not found.');
          setState(() => _isLoading = false);
          return;
        }

        Navigator.pushAndRemoveUntil(
          context,
          PageRouteBuilder(
            pageBuilder:
                (context, animation, secondaryAnimation) => const HomeScreen(),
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
          (route) => false,
        );
      }
    } on FirebaseAuthException catch (e) {
      String message;
      // Debug: print actual error code
      debugPrint('Firebase Auth Error: ${e.code} - ${e.message}');

      switch (e.code) {
        case 'user-not-found':
          message = 'No account found with this email address.';
          break;
        case 'wrong-password':
          message = 'Incorrect password. Please try again.';
          break;
        case 'invalid-email':
          message = 'Please enter a valid email address.';
          break;
        case 'user-disabled':
          message = 'This account has been disabled. Contact support.';
          break;
        case 'too-many-requests':
          message = 'Too many failed attempts. Try again later.';
          break;
        case 'network-request-failed':
          message = 'Network error. Please check your connection.';
          break;
        case 'invalid-credential':
        case 'INVALID_LOGIN_CREDENTIALS':
        case 'unknown':
          // Newer Firebase versions return these for invalid credentials
          message = 'Invalid email or password. Please check and try again.';
          break;
        default:
          // For any other error, show a generic message with the code for debugging
          message = 'Sign in failed. Please check your credentials.';
          debugPrint('Unhandled Firebase error code: ${e.code}');
      }
      _showErrorSnackBar(message);
    } catch (e) {
      debugPrint('Non-Firebase error: $e');
      _showErrorSnackBar('An unexpected error occurred. Please try again.');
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

  void _navigateToForgotPassword() {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder:
            (context, animation, secondaryAnimation) =>
                const PartnerForgetPasswordScreen(),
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
        transitionDuration: AppDurations.medium,
      ),
    );
  }

  void _navigateToSignUp() {
    HapticFeedback.lightImpact();
    // Navigate to new onboarding flow
    final controller = OnboardingController();
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder:
            (context, animation, secondaryAnimation) =>
                OnboardingCategoryScreen(controller: controller),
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
        transitionDuration: AppDurations.medium,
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
          // Subtle gradient background
          _buildBackground(isDark),

          // Main content
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (isTablet || isDesktop) {
                  return _buildTabletLayout(constraints);
                }
                return _buildMobileLayout();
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

  Widget _buildMobileLayout() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: AppSpacing.xxl),
                    _buildHeader(),
                    SizedBox(height: AppSpacing.xxl),
                    _buildForm(),
                    SizedBox(height: AppSpacing.xl),
                    _buildSignUpLink(),
                    SizedBox(height: AppSpacing.xxl),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabletLayout(BoxConstraints constraints) {
    return Center(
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildHeader(),
                  SizedBox(height: AppSpacing.xxl),
                  _buildFormCard(),
                  SizedBox(height: AppSpacing.xl),
                  _buildSignUpLink(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Logo or brand mark
        Container(
          width: 64.w,
          height: 64.w,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primary, AppColors.primaryDark],
            ),
            borderRadius: AppRadius.lgAll,
            boxShadow: AppShadows.softGlow(AppColors.primary),
          ),
          child: Icon(
            Icons.directions_car_rounded,
            color: Colors.black,
            size: AppIconSize.lg,
          ),
        ),

        SizedBox(height: AppSpacing.lg),

        // Welcome text
        Text(
          'Welcome back',
          style: context.textTheme.displayMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: context.textPrimary,
          ),
        ),

        SizedBox(height: AppSpacing.sm),

        Text(
          'Sign in to manage your fleet and bookings',
          style: context.textTheme.bodyLarge?.copyWith(
            color: context.textSecondary,
          ),
        ),

        SizedBox(height: AppSpacing.lg),

        // Partner / Driver Toggle
        Container(
          width: double.infinity,
          height: 48,
          decoration: BoxDecoration(
            color:
                context.isDark ? AppColors.darkSurface : AppColors.lightSurface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: context.dividerColor.withOpacity(0.5)),
          ),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _isDriverLogin = false);
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color:
                          !_isDriverLogin
                              ? AppColors.primary
                              : Colors.transparent,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'Partner',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color:
                            !_isDriverLogin
                                ? Colors.black
                                : context.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _isDriverLogin = true);
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color:
                          _isDriverLogin
                              ? AppColors.primary
                              : Colors.transparent,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'Driver',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color:
                            _isDriverLogin
                                ? Colors.black
                                : context.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Email field
          AppTextField(
            label: 'Email Address',
            hint: 'Enter your email',
            controller: _emailController,
            focusNode: _emailFocusNode,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            onSubmitted: (_) => _passwordFocusNode.requestFocus(),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter your email';
              }
              if (!value.contains('@') || !value.contains('.')) {
                return 'Please enter a valid email';
              }
              return null;
            },
          ),

          SizedBox(height: AppSpacing.lg),

          // Password field
          AppTextField(
            label: 'Password',
            hint: 'Enter your password',
            controller: _passwordController,
            focusNode: _passwordFocusNode,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _signIn(),
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: context.textTertiary,
                size: AppIconSize.sm,
              ),
              onPressed: _togglePasswordVisibility,
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter your password';
              }
              return null;
            },
          ),

          SizedBox(height: AppSpacing.md),

          // Forgot password link
          Align(
            alignment: Alignment.centerRight,
            child: GestureDetector(
              onTap: _navigateToForgotPassword,
              child: Text(
                'Forgot Password?',
                style: context.textTheme.labelLarge?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),

          SizedBox(height: AppSpacing.xl),

          // Sign in button
          AppButton.primary(
            text: 'Sign In',
            onPressed: _isLoading ? null : _signIn,
            isLoading: _isLoading,
            icon: Icons.login_rounded,
          ),
        ],
      ),
    );
  }

  Widget _buildFormCard() {
    final isDark = context.isDark;

    return Container(
      padding: EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        borderRadius: AppRadius.xlAll,
        boxShadow: AppShadows.lg(isDark),
        border: Border.all(
          color: context.dividerColor.withOpacity(0.5),
          width: 1,
        ),
      ),
      child: _buildForm(),
    );
  }

  Widget _buildSignUpLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          "Don't have an account? ",
          style: context.textTheme.bodyMedium?.copyWith(
            color: context.textSecondary,
          ),
        ),
        GestureDetector(
          onTap: _navigateToSignUp,
          child: Text(
            'Sign Up',
            style: context.textTheme.bodyMedium?.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
