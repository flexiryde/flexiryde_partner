// ignore_for_file: avoid_print, use_build_context_synchronously, deprecated_member_use, unused_field, unused_element

import 'package:elites_chauffeur_partner/partner_chat_screen.dart';
import 'home_screen.dart';
import 'partner_analytics_screen.dart' show PartnerAnalyticsScreen;
import 'partner_help_center_screen.dart';
import 'partner_settings_screen.dart';
import 'signin_screeen.dart';
import 'package:elites_chauffeur_partner/partner_your_profile_screen.dart';
import 'package:elites_chauffeur_partner/partner_privacy_policy_screen.dart';
import 'package:elites_chauffeur_partner/partner_terms_and_conditions_screen.dart';
import 'package:elites_chauffeur_partner/partner_wallet_screen.dart';
import 'package:elites_chauffeur_partner/subscription_screen.dart';
import 'package:elites_chauffeur_partner/verification_badge_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme/app_theme.dart';
import 'partner_booking_requests_screen.dart';
import 'widgets/partner_bottom_nav_bar.dart';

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

class _PartnerProfileScreenState extends State<PartnerProfileScreen> with TickerProviderStateMixin {
  final int _currentIndex = 3; 
  final String partnerName = FirebaseAuth.instance.currentUser?.displayName ?? "Partner";
  final String avatarUrl = FirebaseAuth.instance.currentUser?.photoURL ?? "";
  
  bool _isModalVisible = false;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  // Mocked values for demo; replace with real subscription/verification logic
  bool get isElitePro => true; // TODO: Replace with real check
  bool get isVerified => true; // TODO: Replace with real check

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
    ).animate(CurvedAnimation(parent: _animationController, curve: Curves.easeOut));
    
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _onBottomNavTapped(int index) {
    if (index == _currentIndex) return;
    
    Widget page;
    switch(index) {
      case 0:
        page = const HomeScreen();
        break;
      case 1:
        page = const PartnerChatScreen();
        break;
      case 2:
        page = const PartnerBookingRequestsScreen();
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
          padding: const EdgeInsets.fromLTRB(24.0, 24.0, 24.0, 40.0),
          decoration: const BoxDecoration(
            color: AppTheme.surfaceColor,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24.0),
              topRight: Radius.circular(24.0),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.textTertiary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.errorColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.logout,
                  color: AppTheme.errorColor,
                  size: 32,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Log Out',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Are you sure you want to log out?',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppTheme.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.textSecondary,
                        side: BorderSide(color: AppTheme.textTertiary),
                        padding: const EdgeInsets.symmetric(vertical: 16.0),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 16.0),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.errorColor,
                        foregroundColor: AppTheme.textPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 16.0),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
                        elevation: 0,
                      ),
                      onPressed: () async {
                        await FirebaseAuth.instance.signOut();
                        Navigator.pushAndRemoveUntil(
                          context, 
                          PageRouteBuilder(
                            pageBuilder: (context, animation, secondaryAnimation) => const SignInScreen(),
                            transitionsBuilder: (context, animation, secondaryAnimation, child) {
                              return FadeTransition(opacity: animation, child: child);
                            },
                            transitionDuration: const Duration(milliseconds: 300),
                          ), 
                          (route) => false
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
              pageBuilder: (context, animation, secondaryAnimation) => const PartnerYourProfileScreen(),
              transitionsBuilder: (context, animation, secondaryAnimation, child) {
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
              pageBuilder: (context, animation, secondaryAnimation) => const PartnerWalletScreen(),
              transitionsBuilder: (context, animation, secondaryAnimation, child) {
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
        iconColor: AppTheme.successColor,
      ),
      if (isElitePro)
        ProfileMenuItem(
          icon: Icons.verified,
          title: 'Verification Badge',
          subtitle: 'Get verified for extra trust',
          onTap: () {
            Navigator.push(
              context,
              PageRouteBuilder(
                pageBuilder: (context, animation, secondaryAnimation) => const VerificationBadgeScreen(),
                transitionsBuilder: (context, animation, secondaryAnimation, child) {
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
          iconColor: Color(0xFFFFD700),
        ),
      ProfileMenuItem(
        icon: Icons.star_outline,
        title: 'ElitePro Subscription',
        subtitle: 'Upgrade your account',
        onTap: () {
          Navigator.push(
            context,
            PageRouteBuilder(
              pageBuilder: (context, animation, secondaryAnimation) => const PartnerSubscriptionScreen(),
              transitionsBuilder: (context, animation, secondaryAnimation, child) {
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
        iconColor: AppTheme.accentColor,
      ),
      ProfileMenuItem(
        icon: Icons.settings_outlined,
        title: 'Settings',
        subtitle: 'App preferences and configuration',
        onTap: () {
          Navigator.push(
            context,
            PageRouteBuilder(
              pageBuilder: (context, animation, secondaryAnimation) => const PartnerSettingsScreen(),
              transitionsBuilder: (context, animation, secondaryAnimation, child) {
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
              pageBuilder: (context, animation, secondaryAnimation) => const PartnerHelpCenterScreen(),
              transitionsBuilder: (context, animation, secondaryAnimation, child) {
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
              pageBuilder: (context, animation, secondaryAnimation) => const PartnerPrivacyPolicyScreen(),
              transitionsBuilder: (context, animation, secondaryAnimation, child) {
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
              pageBuilder: (context, animation, secondaryAnimation) => const PartnerTermsAndConditionsScreen(),
              transitionsBuilder: (context, animation, secondaryAnimation, child) {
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
        icon: Icons.analytics_outlined,
        title: 'Analytics',
        subtitle: 'View performance insights',
        onTap: () {
          Navigator.push(
            context,
            PageRouteBuilder(
              pageBuilder: (context, animation, secondaryAnimation) => const PartnerAnalyticsScreen(),
              transitionsBuilder: (context, animation, secondaryAnimation, child) {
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
        iconColor: AppTheme.infoColor,
      ),
      ProfileMenuItem(
        icon: Icons.logout,
        title: 'Log Out',
        subtitle: 'Sign out of your account',
        onTap: _handleLogout,
        isDestructive: true,
        iconColor: AppTheme.errorColor,
      ),
    ];

    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Stack(
        children: [
          CustomScrollView(
            slivers: <Widget>[
              // Profile Header
              SliverAppBar(
                backgroundColor: AppTheme.backgroundColor,
                pinned: true,
                elevation: 0,
                automaticallyImplyLeading: false,
                expandedHeight: 280,
                flexibleSpace: FlexibleSpaceBar(
                  background: _buildProfileHeader(),
                ),
              ),
              
              // Menu Items
              SliverToBoxAdapter(
                child: SlideTransition(
                  position: _slideAnimation,
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                  child: Padding(
                      padding: const EdgeInsets.all(24),
                    child: Column(
                        children: [
                          _buildMenuSection('Account', menuItems.take(3).toList()),
                          const SizedBox(height: 24),
                          _buildMenuSection('Preferences', menuItems.skip(3).take(2).toList()),
                          const SizedBox(height: 24),
                          _buildMenuSection('Legal', menuItems.skip(5).take(2).toList()),
                          const SizedBox(height: 24),
                          _buildMenuSection('Other', menuItems.skip(7).toList()),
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
      decoration: const BoxDecoration(
        gradient: AppTheme.primaryGradient,
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
      child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
        children: [
              // Profile Avatar
              FadeTransition(
                opacity: _fadeAnimation,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.accentColor, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.accentColor.withOpacity(0.3),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: avatarUrl.isNotEmpty
                        ? Image.network(
                            avatarUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Container(
                              color: AppTheme.cardColor,
                              child: Icon(
                                Icons.person,
                                size: 50,
                                color: AppTheme.textTertiary,
                              ),
                            ),
                          )
                        : Container(
                            color: AppTheme.cardColor,
                            child: Icon(
                              Icons.person,
                              size: 50,
                              color: AppTheme.textTertiary,
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              
              // Profile Name
              FadeTransition(
                opacity: _fadeAnimation,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      partnerName,
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (isElitePro && isVerified) ...[
                      const SizedBox(width: 8),
                      Icon(Icons.verified, color: Color(0xFFFFD700), size: 28),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),
              
              // Profile Status
              FadeTransition(
                opacity: _fadeAnimation,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.successColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: AppTheme.successColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Active Partner',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: AppTheme.successColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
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
            color: AppTheme.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        Container(
        decoration: BoxDecoration(
            color: AppTheme.surfaceColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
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
            color: AppTheme.textTertiary.withOpacity(0.1),
            width: 0.5,
          ),
        ),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: (item.iconColor ?? AppTheme.textSecondary).withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          item.icon,
            color: item.iconColor ?? AppTheme.textSecondary,
            size: 20,
        ),
      ),
      title: Text(
        item.title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: item.isDestructive ? AppTheme.errorColor : AppTheme.textPrimary,
            fontWeight: FontWeight.w500,
          ),
        ),
        subtitle: item.subtitle != null ? Text(
          item.subtitle!,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppTheme.textSecondary,
          ),
        ) : null,
        trailing: Icon(
          Icons.chevron_right,
          color: AppTheme.textTertiary,
          size: 20,
        ),
        onTap: item.onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
    );
  }
}
