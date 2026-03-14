// ignore_for_file: avoid_print, use_build_context_synchronously, deprecated_member_use, unused_field, unused_element

import 'home_screen.dart';
import 'partner_help_center_screen.dart';
import 'partner_settings_screen.dart';
import 'signin_screeen.dart';
import 'partner_chat_screen.dart';
import 'partner_your_profile_screen.dart';
import 'partner_privacy_policy_screen.dart';
import 'partner_terms_and_conditions_screen.dart';
import 'partner_wallet_screen.dart';
import 'verification_badge_screen.dart';
import 'driver/driver_management_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme/app_theme.dart';
import 'order_screen.dart';
import 'widgets/partner_bottom_nav_bar.dart';
import 'services/subscription_service.dart';
import 'services/verification_service.dart';
import 'models/subscription.dart';
import 'dart:async';

// Data Model for a Profile Menu Item
class ProfileMenuItem {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool isDestructive;
  final Color? iconColor;

  ProfileMenuItem({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
    this.isDestructive = false,
    this.iconColor,
  });
}

// Profile Screen Widget
class PartnerProfileScreen extends StatefulWidget {
  const PartnerProfileScreen({super.key});

  @override
  State<PartnerProfileScreen> createState() => _PartnerProfileScreenState();
}

class _PartnerProfileScreenState extends State<PartnerProfileScreen>
    with TickerProviderStateMixin {
  final int _currentIndex = 3;
  final String partnerName =
      FirebaseAuth.instance.currentUser?.displayName ?? "Partner";
  final String avatarUrl = FirebaseAuth.instance.currentUser?.photoURL ?? "";

  bool _isModalVisible = false;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  PartnerSubscription? _subscription;
  String _verificationStatus = 'none';
  bool _isLoading = false;
  String? _error;
  late Stream<PartnerSubscription?> _subscriptionStream;
  late Stream<String> _verificationStream;
  late StreamSubscription _subListener;
  late StreamSubscription _verListener;

  bool get isVerified => _verificationStatus == 'approved';

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    _animationController.forward();

    _subscriptionStream = SubscriptionService.getSubscriptionStream();
    _verificationStream = VerificationService.getVerificationStatusStream();
    _listenToStreams();
  }

  void _listenToStreams() {
    _isLoading = true;
    _error = null;
    _subListener = _subscriptionStream.listen(
      (sub) {
        setState(() {
          _subscription = sub;
          _isLoading = false;
        });
      },
      onError: (e) {
        setState(() {
          _error = 'Failed to load subscription info';
          _isLoading = false;
        });
      },
    );
    _verListener = _verificationStream.listen(
      (status) {
        setState(() {
          _verificationStatus = status;
        });
      },
      onError: (e) {
        setState(() {
          _error = 'Failed to load verification status';
        });
      },
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    _subListener.cancel();
    _verListener.cancel();
    super.dispose();
  }

  void _onBottomNavTapped(int index) {
    if (index == _currentIndex) return;

    Widget page;
    switch (index) {
      case 0:
        page = const HomeScreen();
        break;
      case 1:
        page = const PartnerChatScreen();
        break;
      case 2:
        page = const OrderScreen();
        break;
      default:
        return;
    }

    Navigator.pushAndRemoveUntil(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => page,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
      (route) => false,
    );
  }

  void _handleLogout() {
    setState(() => _isModalVisible = true);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (BuildContext context) {
        return Container(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            40.0,
          ),
          decoration: BoxDecoration(
            color: AppColors.darkSurface,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(AppSpacing.lg),
              topRight: Radius.circular(AppSpacing.lg),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.darkTextTertiary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              SizedBox(height: AppSpacing.lg),
              Container(
                padding: EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.logout,
                  color: AppColors.error,
                  size: AppIconSize.md,
                ),
              ),
              SizedBox(height: AppSpacing.md),
              Text(
                'Log Out',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkTextPrimary,
                ),
              ),
              SizedBox(height: AppSpacing.sm),
              Text(
                'Are you sure you want to log out?',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppColors.darkTextSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.darkTextSecondary,
                        side: BorderSide(color: AppColors.darkTextTertiary),
                        padding: const EdgeInsets.symmetric(vertical: 48.0 / 3),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                  ),
                  SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.error,
                        foregroundColor: AppColors.darkTextPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 48.0 / 3),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                        elevation: 0,
                      ),
                      onPressed: () async {
                        await FirebaseAuth.instance.signOut();
                        Navigator.pushAndRemoveUntil(
                          context,
                          PageRouteBuilder(
                            pageBuilder:
                                (context, animation, secondaryAnimation) =>
                                    const SignInScreen(),
                            transitionsBuilder: (
                              context,
                              animation,
                              secondaryAnimation,
                              child,
                            ) {
                              return FadeTransition(
                                opacity: animation,
                                child: child,
                              );
                            },
                            transitionDuration: const Duration(
                              milliseconds: 300,
                            ),
                          ),
                          (route) => false,
                        );
                      },
                      child: const Text('Yes, Log Out'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    ).whenComplete(() {
      setState(() => _isModalVisible = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<ProfileMenuItem> menuItems = [
      ProfileMenuItem(
        icon: Icons.person_outline,
        title: 'Your Profile',
        subtitle: 'Manage your personal information',
        onTap: () {
          Navigator.push(
            context,
            PageRouteBuilder(
              pageBuilder:
                  (context, animation, secondaryAnimation) =>
                      const PartnerYourProfileScreen(),
              transitionsBuilder: (
                context,
                animation,
                secondaryAnimation,
                child,
              ) {
                return SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(1, 0),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                );
              },
              transitionDuration: const Duration(milliseconds: 300),
            ),
          );
        },
      ),
      ProfileMenuItem(
        icon: Icons.account_balance_wallet_outlined,
        title: 'Wallet',
        subtitle: 'View earnings and transactions',
        onTap: () {
          Navigator.push(
            context,
            PageRouteBuilder(
              pageBuilder:
                  (context, animation, secondaryAnimation) =>
                      const PartnerWalletScreen(),
              transitionsBuilder: (
                context,
                animation,
                secondaryAnimation,
                child,
              ) {
                return SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(1, 0),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                );
              },
              transitionDuration: const Duration(milliseconds: 300),
            ),
          );
        },
        iconColor: AppColors.success,
      ),
      ProfileMenuItem(
        icon: Icons.badge_outlined,
        title: 'Driver Management',
        subtitle: 'Manage your fleet drivers and assignments',
        onTap: () {
          Navigator.push(
            context,
            PageRouteBuilder(
              pageBuilder:
                  (context, animation, secondaryAnimation) =>
                      const DriverManagementScreen(),
              transitionsBuilder: (
                context,
                animation,
                secondaryAnimation,
                child,
              ) {
                return SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(1, 0),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                );
              },
              transitionDuration: const Duration(milliseconds: 300),
            ),
          );
        },
        iconColor: AppColors.primary,
      ),
      ProfileMenuItem(
        icon: Icons.verified,
        title: 'Verification Badge',
        subtitle:
            isVerified
                ? 'You are verified'
                : (_verificationStatus == 'pending'
                    ? 'Verification pending'
                    : (_verificationStatus == 'rejected'
                        ? 'Verification rejected'
                        : 'Get verified for extra trust')),
        onTap: () {
          Navigator.push(
            context,
            PageRouteBuilder(
              pageBuilder:
                  (context, animation, secondaryAnimation) =>
                      const VerificationBadgeScreen(),
              transitionsBuilder: (
                context,
                animation,
                secondaryAnimation,
                child,
              ) {
                return SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(1, 0),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                );
              },
              transitionDuration: const Duration(milliseconds: 300),
            ),
          );
        },
        iconColor: AppColors.primary,
      ),
      ProfileMenuItem(
        icon: Icons.settings_outlined,
        title: 'Settings',
        subtitle: 'App preferences and configuration',
        onTap: () {
          Navigator.push(
            context,
            PageRouteBuilder(
              pageBuilder:
                  (context, animation, secondaryAnimation) =>
                      const PartnerSettingsScreen(),
              transitionsBuilder: (
                context,
                animation,
                secondaryAnimation,
                child,
              ) {
                return SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(1, 0),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                );
              },
              transitionDuration: const Duration(milliseconds: 300),
            ),
          );
        },
      ),
      ProfileMenuItem(
        icon: Icons.help_outline,
        title: 'Help Center',
        subtitle: 'Get support and assistance',
        onTap: () {
          Navigator.push(
            context,
            PageRouteBuilder(
              pageBuilder:
                  (context, animation, secondaryAnimation) =>
                      const PartnerHelpCenterScreen(),
              transitionsBuilder: (
                context,
                animation,
                secondaryAnimation,
                child,
              ) {
                return SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(1, 0),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                );
              },
              transitionDuration: const Duration(milliseconds: 300),
            ),
          );
        },
      ),
      ProfileMenuItem(
        icon: Icons.shield_outlined,
        title: 'Privacy Policy',
        subtitle: 'How we protect your data',
        onTap: () {
          Navigator.push(
            context,
            PageRouteBuilder(
              pageBuilder:
                  (context, animation, secondaryAnimation) =>
                      const PartnerPrivacyPolicyScreen(),
              transitionsBuilder: (
                context,
                animation,
                secondaryAnimation,
                child,
              ) {
                return SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(1, 0),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                );
              },
              transitionDuration: const Duration(milliseconds: 300),
            ),
          );
        },
      ),
      ProfileMenuItem(
        icon: Icons.gavel_outlined,
        title: 'Terms & Conditions',
        subtitle: 'Service terms and agreements',
        onTap: () {
          Navigator.push(
            context,
            PageRouteBuilder(
              pageBuilder:
                  (context, animation, secondaryAnimation) =>
                      const PartnerTermsAndConditionsScreen(),
              transitionsBuilder: (
                context,
                animation,
                secondaryAnimation,
                child,
              ) {
                return SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(1, 0),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                );
              },
              transitionDuration: const Duration(milliseconds: 300),
            ),
          );
        },
      ),
      ProfileMenuItem(
        icon: Icons.logout,
        title: 'Log Out',
        subtitle: 'Sign out of your account',
        onTap: _handleLogout,
        isDestructive: true,
        iconColor: AppColors.error,
      ),
    ];

    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);

    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      body: Stack(
        children: [
          CustomScrollView(
            slivers: <Widget>[
              // Profile Header
              SliverAppBar(
                backgroundColor: AppColors.darkBackground,
                pinned: true,
                elevation: 0,
                automaticallyImplyLeading: false,
                expandedHeight: 185,
                flexibleSpace: FlexibleSpaceBar(
                  background: Column(children: [_buildProfileHeader()]),
                ),
              ),

              // Menu Items
              SliverToBoxAdapter(
                child: SlideTransition(
                  position: _slideAnimation,
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: Padding(
                      padding: EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        children: [
                          _buildMenuSection(
                            'Account',
                            menuItems
                                .take(5)
                                .toList(), // Increased by 1 to include Driver Management
                          ),
                          SizedBox(height: AppSpacing.lg),
                          _buildMenuSection(
                            'Preferences',
                            menuItems
                                .skip(5)
                                .take(2)
                                .toList(), // Adjust skip accordingly
                          ),
                          SizedBox(height: AppSpacing.lg),
                          _buildMenuSection(
                            'Legal',
                            menuItems
                                .skip(7)
                                .toList(), // Adjust skip accordingly
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: const PartnerBottomNavBar(currentIndex: 3),
    );
  }

  Widget _buildProfileHeader() {
    return Container(
      color: AppColors.darkBackground,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Profile Avatar
              FadeTransition(
                opacity: _fadeAnimation,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.darkTextPrimary,
                      width: 3,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child:
                        avatarUrl.isNotEmpty
                            ? Image.network(
                              avatarUrl,
                              fit: BoxFit.cover,
                              errorBuilder:
                                  (context, error, stackTrace) => Container(
                                    color: AppColors.darkCard,
                                    child: Icon(
                                      Icons.person,
                                      size: AppIconSize.lg,
                                      color: AppColors.darkTextTertiary,
                                    ),
                                  ),
                            )
                            : Container(
                              color: AppColors.darkCard,
                              child: Icon(
                                Icons.person,
                                size: AppIconSize.lg,
                                color: AppColors.darkTextTertiary,
                              ),
                            ),
                  ),
                ),
              ),
              SizedBox(height: AppSpacing.md),

              // Profile Name
              FadeTransition(
                opacity: _fadeAnimation,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      partnerName,
                      style: Theme.of(
                        context,
                      ).textTheme.headlineMedium?.copyWith(
                        color: AppColors.darkTextPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (isVerified) ...[
                      SizedBox(width: AppSpacing.xs),
                      Icon(Icons.verified, color: AppColors.primary, size: 16),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuSection(String title, List<ProfileMenuItem> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: context.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: context.surfaceColor,
            border: Border.all(
              color:
                  context.isDark
                      ? AppColors.darkDivider
                      : AppColors.lightDivider,
            ),
            borderRadius: BorderRadius.circular(AppSpacing.md),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: items.map((item) => _buildMenuItem(item)).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildMenuItem(ProfileMenuItem item) {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: context.textTertiary.withValues(alpha: 0.1),
            width: 0.5,
          ),
        ),
      ),
      child: ListTile(
        leading: Container(
          padding: EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: (item.iconColor ?? context.textSecondary).withValues(
              alpha: 0.1,
            ),
            borderRadius: BorderRadius.circular(AppSpacing.sm),
          ),
          child: Icon(
            item.icon,
            color: item.iconColor ?? context.textSecondary,
            size: AppIconSize.sm,
          ),
        ),
        title: Text(
          item.title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: item.isDestructive ? AppColors.error : context.textPrimary,
            fontWeight: FontWeight.w500,
          ),
        ),
        subtitle:
            item.subtitle != null
                ? Text(
                  item.subtitle!,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
                )
                : null,
        trailing: Icon(
          Icons.chevron_right,
          color: context.textTertiary,
          size: AppIconSize.sm,
        ),
        onTap: item.onTap,
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
      ),
    );
  }
}
