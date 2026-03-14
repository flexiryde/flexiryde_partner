/// Responsive refactor: Uses flutter_screenutil and responsive_builder for adaptive layout.

library;

import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'partner_car_details_screen.dart';
import 'models/partner_car.dart';
import 'partner_chat_screen.dart';
import 'partner_profile_screen.dart';
import 'services/wallet_service.dart';
import 'models/wallet.dart';
import 'services/notification_service.dart';
import 'partner_notification_center_screen.dart';
import 'order_screen.dart';
import 'theme/app_theme.dart';
import 'widgets/partner_bottom_nav_bar.dart';
import 'package:overlay_support/overlay_support.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'add_car_screen.dart';

// --- Data Models for this screen ---
class Metric {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final String? subtitle;

  Metric({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.subtitle,
  });
}

// --- Custom Metric Card Widget ---
class MetricCard extends StatelessWidget {
  final Metric metric;
  const MetricCard({required this.metric, super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(AppSpacing.smd),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: context.dividerColor),
        boxShadow: AppShadows.sm(context.isDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: metric.color.withOpacity(0.15),
                  borderRadius: AppRadius.smAll,
                ),
                child: Icon(
                  metric.icon,
                  color: metric.color,
                  size: AppIconSize.sm,
                ),
              ),
              const Spacer(),
              if (metric.subtitle != null)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xxs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.success.withOpacity(0.15),
                    borderRadius: AppRadius.fullAll,
                  ),
                  child: Text(
                    metric.subtitle!,
                    style: context.textTheme.labelSmall?.copyWith(
                      color: AppColors.success,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: AppSpacing.sm),
          Text(
            metric.value,
            style: context.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: AppSpacing.xs),
          Text(
            metric.label,
            style: context.textTheme.bodySmall?.copyWith(
              color: context.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

// --- Custom Car Card Widget ---
class ModernCarCard extends StatelessWidget {
  final PartnerCar car;
  final double screenWidth;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onToggleStatus;

  const ModernCarCard({
    super.key,
    required this.car,
    required this.screenWidth,
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.onToggleStatus,
  });

  @override
  Widget build(BuildContext context) {
    final isDesktop = screenWidth >= 1200;
    final isTablet = screenWidth >= 900 && screenWidth < 1200;
    final isMobile = screenWidth < 900;

    final cardPadding =
        isDesktop
            ? AppSpacing.lg
            : isTablet
            ? AppSpacing.mlg
            : AppSpacing.sm;
    final imageSize =
        isDesktop
            ? 110.0
            : isTablet
            ? 90.0
            : isMobile
            ? 100.0
            : 120.0;
    final spacing =
        isDesktop
            ? AppSpacing.mlg
            : isTablet
            ? AppSpacing.md
            : AppSpacing.sm;
    final actionColumnWidth =
        isDesktop
            ? 56.0
            : isTablet
            ? 48.0
            : 40.0;

    final String? imageUrl = car.coverImageUrl;
    final bool hasImage = imageUrl != null && imageUrl.isNotEmpty;
    final String fallbackAsset =
        car.imageAsset.isNotEmpty
            ? car.imageAsset
            : 'assets/images/home/car_placeholder_1.png';

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppDurations.fast,
        curve: Curves.easeInOut,
        margin: EdgeInsets.symmetric(
          vertical: AppSpacing.sm,
          horizontal: AppSpacing.xxs,
        ),
        child: Container(
          padding: EdgeInsets.all(cardPadding),
          decoration: BoxDecoration(
            color: context.cardColor,
            borderRadius: AppRadius.mdAll,
            border: Border.all(color: context.dividerColor),
            boxShadow: AppShadows.sm(context.isDark),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Car image
              Container(
                width: imageSize,
                height: imageSize,
                decoration: BoxDecoration(
                  borderRadius: AppRadius.mdAll,
                  color: context.surfaceColor,
                  image:
                      hasImage
                          ? DecorationImage(
                            image: NetworkImage(imageUrl),
                            fit: BoxFit.cover,
                          )
                          : DecorationImage(
                            image: AssetImage(fallbackAsset),
                            fit: BoxFit.cover,
                          ),
                ),
                child:
                    !hasImage && fallbackAsset.isEmpty
                        ? Icon(
                          Icons.directions_car,
                          color: context.textTertiary,
                          size: imageSize * 0.3,
                        )
                        : null,
              ),
              SizedBox(width: spacing),
              // Car details
              Flexible(
                fit: FlexFit.tight,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      car.brand.isNotEmpty ? car.brand : 'No Brand',
                      style: context.textTheme.labelSmall?.copyWith(
                        color: context.textTertiary,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: AppSpacing.xxs),
                    Text(
                      car.model.isNotEmpty ? car.model : 'Unknown Model',
                      style: context.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xxs,
                          ),
                          decoration: BoxDecoration(
                            color:
                                car.isActive
                                    ? AppColors.success.withOpacity(0.15)
                                    : AppColors.error.withOpacity(0.15),
                            borderRadius: AppRadius.fullAll,
                          ),
                          child: Text(
                            car.isActive ? 'Active' : 'Inactive',
                            style: context.textTheme.labelSmall?.copyWith(
                              color:
                                  car.isActive
                                      ? AppColors.success
                                      : AppColors.error,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        SizedBox(width: AppSpacing.sm),
                        if (car.pricePerDay.isNotEmpty)
                          Flexible(
                            child: Text(
                              car.pricePerDay,
                              style: context.textTheme.labelSmall?.copyWith(
                                color: context.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: actionColumnWidth,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: Icon(
                        Icons.edit_outlined,
                        color: AppColors.primary,
                        size: AppIconSize.sm,
                      ),
                      tooltip: 'Edit',
                      onPressed: onEdit,
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.delete_outline,
                        color: AppColors.error,
                        size: AppIconSize.sm,
                      ),
                      tooltip: 'Delete',
                      onPressed: onDelete,
                    ),
                    IconButton(
                      icon: Icon(
                        car.isActive ? Icons.toggle_on : Icons.toggle_off,
                        color:
                            car.isActive
                                ? AppColors.success
                                : context.textTertiary,
                        size: AppIconSize.lg,
                      ),
                      tooltip: car.isActive ? 'Deactivate' : 'Activate',
                      onPressed: onToggleStatus,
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
}

// --- Responsive Breakpoints ---
class ResponsiveBreakpoints {
  static const double mobile = 600;
  static const double tablet = 900;
  static const double desktop = 1200;

  static bool isMobile(double width) => width < mobile;
  static bool isTablet(double width) => width >= mobile && width < tablet;
  static bool isDesktop(double width) => width >= tablet;
}

// --- Partner Home Screen Widget ---
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  final int _currentIndex = 0;
  final User? _user = FirebaseAuth.instance.currentUser;
  final String _partnerName =
      FirebaseAuth.instance.currentUser?.displayName ?? 'Partner';

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  String _getInitials(String? name) {
    if (name == null || name.isEmpty) return 'P';
    final parts = name.trim().split(' ');
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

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
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _onBottomNavTapped(int index) {
    if (index == _currentIndex) return;

    Widget page;
    switch (index) {
      case 1:
        page = const PartnerChatScreen();
        break;
      case 2:
        page = const OrderScreen();
        break;
      case 3:
        page = const PartnerProfileScreen();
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

  void _navigateToAddCar() {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder:
            (context, animation, secondaryAnimation) => const AddCarScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
    ).then((_) => setState(() {}));
  }

  void _navigateToCarDetails(PartnerCar car) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder:
            (context, animation, secondaryAnimation) =>
                PartnerCarDetailsScreen(car: car),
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
    ).then((_) {
      setState(() {});
    });
  }

  Future<void> _updateCarStatus(String carId, bool isActive) async {
    try {
      await FirebaseFirestore.instance.collection('cars').doc(carId).update({
        'isAvailable': isActive,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isActive
                  ? 'Car activated successfully'
                  : 'Car deactivated successfully',
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update status: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          ),
        );
      }
    }
  }

  Future<void> _deleteCar(String carId) async {
    try {
      await FirebaseFirestore.instance.collection('cars').doc(carId).delete();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("Car listing deleted successfully."),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Failed to delete car: $e"),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          ),
        );
      }
    }
  }

  void _showDeleteConfirmationDialog(String carId) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: dialogContext.cardColor,
          shape: RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
          title: Text(
            'Delete Car?',
            style: dialogContext.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'Are you sure you want to permanently delete this car listing? This action cannot be undone.',
            style: dialogContext.textTheme.bodyMedium?.copyWith(
              color: dialogContext.textSecondary,
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: Text(
                'Cancel',
                style: TextStyle(color: dialogContext.textSecondary),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
              ),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _deleteCar(carId);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Use the theme from context (respects light/dark mode)
    final isDark = context.isDark;

    return Scaffold(
      backgroundColor: context.backgroundColor,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return _buildMainContent(
              context,
              Theme.of(context),
              Theme.of(context).colorScheme,
              constraints,
            );
          },
        ),
      ),
      floatingActionButton: LayoutBuilder(
        builder: (context, constraints) {
          final screenWidth = constraints.maxWidth;
          final isLargeScreen = screenWidth >= 1200;

          return FloatingActionButton(
            onPressed: _navigateToAddCar,
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.black,
            elevation: 8,
            child: Icon(Icons.add, size: isLargeScreen ? 32 : 28),
          );
        },
      ),
      bottomNavigationBar: const PartnerBottomNavBar(currentIndex: 0),
    );
  }

  Widget _buildMainContent(
    BuildContext context,
    ThemeData theme,
    ColorScheme colorScheme,
    BoxConstraints constraints,
  ) {
    final screenWidth = constraints.maxWidth;
    final screenHeight = constraints.maxHeight;
    final isMobile = screenWidth < 900;
    final isTablet = screenWidth >= 900 && screenWidth < 1200;
    final isDesktop = screenWidth >= 1200;
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    // Responsive padding calculations
    final horizontalPadding =
        isDesktop
            ? screenWidth * 0.08
            : isTablet
            ? screenWidth * 0.06
            : 20;
    final verticalPadding =
        isDesktop
            ? 32
            : isTablet
            ? 24
            : 16;

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: isDesktop ? 1200.0 : double.infinity,
        ),
        child: CustomScrollView(
          slivers: [
            // Responsive App Bar
            _buildResponsiveAppBar(
              context,
              theme,
              colorScheme,
              screenWidth,
              horizontalPadding.toDouble(),
              isMobile,
              isTablet,
              isDesktop,
            ),
            // Content
            SliverToBoxAdapter(
              child: SlideTransition(
                position: _slideAnimation,
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding.toDouble(),
                      vertical: verticalPadding.toDouble(),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildMetricsSection(
                          theme: theme,
                          colorScheme: colorScheme,
                          screenWidth: screenWidth,
                          isMobile: isMobile,
                          isTablet: isTablet,
                          isDesktop: isDesktop,
                        ),
                        SizedBox(
                          height:
                              isDesktop
                                  ? 48
                                  : isTablet
                                  ? 32
                                  : 24,
                        ),
                        _buildSectionTitle('Your Fleet'),
                        SizedBox(
                          height:
                              isDesktop
                                  ? 24
                                  : isTablet
                                  ? 20
                                  : 16,
                        ),
                        _buildCarList(
                          screenWidth: screenWidth,
                          isMobile: isMobile,
                          isTablet: isTablet,
                          isDesktop: isDesktop,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResponsiveAppBar(
    BuildContext context,
    ThemeData theme,
    ColorScheme colorScheme,
    double screenWidth,
    double horizontalPadding,
    bool isMobile,
    bool isTablet,
    bool isDesktop,
  ) {
    final appBarHeight =
        isDesktop
            ? 90.0
            : isTablet
            ? 80.0
            : 70.0;
    final avatarRadius =
        isDesktop
            ? 24.0
            : isTablet
            ? 22.0
            : 20.0;

    return SliverAppBar(
      backgroundColor: AppColors.darkBackground,
      elevation: 0,
      pinned: true,
      expandedHeight: appBarHeight,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          color: AppColors.darkBackground,
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: isMobile ? 8.0 : 14.0,
              ),
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    // ── Single Row: Avatar + Info + Notification Bell ──
                    Row(
                      children: [
                        // Avatar with online indicator
                        GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (context) => const PartnerProfileScreen(),
                              ),
                            );
                          },
                          child: Stack(
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.15),
                                    width: 2.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.12),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child:
                                    _user?.photoURL != null &&
                                            _user!.photoURL!.isNotEmpty
                                        ? CircleAvatar(
                                          radius: avatarRadius,
                                          backgroundColor: Colors.white
                                              .withOpacity(0.1),
                                          backgroundImage: NetworkImage(
                                            _user.photoURL!,
                                          ),
                                        )
                                        : CircleAvatar(
                                          radius: avatarRadius,
                                          backgroundColor: Colors.white
                                              .withOpacity(0.12),
                                          child: Text(
                                            _getInitials(_partnerName),
                                            style: theme.textTheme.titleMedium
                                                ?.copyWith(
                                                  color: Colors.white
                                                      .withOpacity(0.9),
                                                  fontWeight: FontWeight.w700,
                                                  fontSize:
                                                      isMobile ? 15.0 : 18.0,
                                                ),
                                          ),
                                        ),
                              ),
                              // Online indicator dot
                              Positioned(
                                bottom: 1,
                                right: 1,
                                child: Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: AppColors.success,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.darkBackground,
                                      width: 2,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: isMobile ? 14.0 : 18.0),
                        // Name + subtitle
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _partnerName,
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: isMobile ? 17.0 : 20.0,
                                  height: 1.2,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Welcome back, manage your fleet 🚗',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: Colors.white.withOpacity(0.7),
                                  fontWeight: FontWeight.w400,
                                  fontSize: isMobile ? 11.0 : 12.0,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Notification bell
                        _buildNotificationIcon(
                          context,
                          theme,
                          colorScheme,
                          isMobile ? 18.0 : 22.0,
                          isDesktop,
                          isTablet,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationIcon(
    BuildContext context,
    ThemeData theme,
    ColorScheme colorScheme,
    double iconSize,
    bool isDesktop,
    bool isTablet,
  ) {
    return StreamBuilder<int>(
      stream: NotificationService.getUnreadCount(_user?.uid ?? ''),
      builder: (context, snapshot) {
        final unreadCount = snapshot.data ?? 0;
        return GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const PartnerNotificationCenterScreen(),
              ),
            );
          },
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  Icons.notifications_none_rounded,
                  color: Colors.white.withOpacity(0.9),
                  size: iconSize,
                ),
                if (unreadCount > 0)
                  Positioned(
                    right: -6,
                    top: -6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        borderRadius: AppRadius.fullAll,
                        border: Border.all(
                          color: AppColors.primary,
                          width: 1.5,
                        ),
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 18,
                        minHeight: 16,
                      ),
                      child: Text(
                        unreadCount > 99 ? '99+' : '$unreadCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMetricsSection({
    required ThemeData theme,
    required ColorScheme colorScheme,
    required double screenWidth,
    required bool isMobile,
    required bool isTablet,
    required bool isDesktop,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Overview',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w600,
            fontSize:
                isDesktop
                    ? 20.0
                    : isTablet
                    ? 18.0
                    : 16.0,
          ),
        ),
        SizedBox(
          height:
              isDesktop
                  ? 20.0
                  : isTablet
                  ? 16.0
                  : 12.0,
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final availableWidth = constraints.maxWidth;
            final useGrid = availableWidth > 700;

            if (useGrid) {
              // Use responsive grid for larger screens
              final crossAxisCount = availableWidth > 1000 ? 4 : 2;
              final childAspectRatio = crossAxisCount == 4 ? 1.6 : 1.8;

              return GridView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  mainAxisSpacing:
                      isDesktop
                          ? 20.0
                          : isTablet
                          ? 16.0
                          : 12.0,
                  crossAxisSpacing:
                      isDesktop
                          ? 20.0
                          : isTablet
                          ? 16.0
                          : 12.0,
                  childAspectRatio: childAspectRatio,
                ),
                children: [
                  _buildTotalEarningsMetric(),
                  _buildFleetRatingMetric(),
                  _buildActiveBookingsMetric(),
                  _buildFleetSizeMetric(),
                ],
              );
            } else {
              // Use responsive rows for smaller screens
              final spacing =
                  isDesktop
                      ? 16.0
                      : isTablet
                      ? 12.0
                      : 8.0;
              final runSpacing =
                  isDesktop
                      ? 16.0
                      : isTablet
                      ? 12.0
                      : 8.0;

              return Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: _buildTotalEarningsMetric()),
                      SizedBox(width: spacing),
                      Expanded(child: _buildFleetRatingMetric()),
                    ],
                  ),
                  SizedBox(height: runSpacing),
                  Row(
                    children: [
                      Expanded(child: _buildActiveBookingsMetric()),
                      SizedBox(width: spacing),
                      Expanded(child: _buildFleetSizeMetric()),
                    ],
                  ),
                ],
              );
            }
          },
        ),
      ],
    );
  }

  Widget _buildTotalEarningsMetric() {
    return StreamBuilder<WalletBalance?>(
      stream: Stream.periodic(
        const Duration(minutes: 1),
        (_) => WalletService.getWalletBalance(),
      ).asyncMap((future) => future),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildMetricCard(
            Metric(
              label: 'Total Earnings',
              value: 'N0.0K',
              subtitle: 'Error loading data',
              icon: Icons.attach_money,
              color: AppColors.error,
            ),
          );
        }

        if (!snapshot.hasData) {
          return _buildMetricCard(
            Metric(
              label: 'Total Earnings',
              value: 'N0.0K',
              subtitle: 'Loading...',
              icon: Icons.attach_money,
              color: AppColors.success,
            ),
          );
        }

        final balance = snapshot.data;
        final totalEarnings = balance?.totalEarnings ?? 0.0;

        // Format earnings value
        String formattedValue;
        if (totalEarnings >= 1000000) {
          formattedValue = 'N${(totalEarnings / 1000000).toStringAsFixed(1)}M';
        } else if (totalEarnings >= 1000) {
          formattedValue = 'N${(totalEarnings / 1000).toStringAsFixed(1)}K';
        } else {
          formattedValue = 'N${totalEarnings.toStringAsFixed(0)}';
        }

        // Get percentage change from real data
        final percentageChange = _calculateEarningsPercentageChange(
          totalEarnings,
        );

        return _buildMetricCard(
          Metric(
            label: 'Total Earnings',
            value: formattedValue,
            subtitle: percentageChange,
            icon: Icons.attach_money,
            color: AppColors.success,
          ),
        );
      },
    );
  }

  String _calculateEarningsPercentageChange(double currentEarnings) {
    if (currentEarnings <= 0) return 'No earnings yet';

    // For now, return a mock percentage change
    // In a real app, you would compare with previous month's earnings
    return '+12% this month';
  }

  Widget _buildFleetRatingMetric() {
    return StreamBuilder<QuerySnapshot>(
      stream:
          FirebaseFirestore.instance
              .collection('orders')
              .where(
                'hostId',
                isEqualTo: FirebaseAuth.instance.currentUser?.uid,
              )
              .where('status', isEqualTo: 'completed')
              .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildMetricCard(
            Metric(
              label: 'Fleet Rating',
              value: '0.0',
              subtitle: 'Error loading data',
              icon: Icons.star,
              color: AppColors.error,
            ),
          );
        }

        if (!snapshot.hasData) {
          return _buildMetricCard(
            Metric(
              label: 'Fleet Rating',
              value: '0.0',
              subtitle: 'Loading...',
              icon: Icons.star,
              color: AppColors.warning,
            ),
          );
        }

        final completedOrders = snapshot.data!.docs;
        double totalRating = 0.0;
        int reviewCount = 0;

        // Calculate average rating from completed orders
        for (final doc in completedOrders) {
          final data = doc.data() as Map<String, dynamic>;
          final rating = data['rating'] as double?;
          if (rating != null && rating > 0) {
            totalRating += rating;
            reviewCount++;
          }
        }

        final averageRating = reviewCount > 0 ? totalRating / reviewCount : 0.0;
        final subtitle =
            reviewCount > 0
                ? 'Based on $reviewCount reviews'
                : 'No reviews yet';

        return _buildMetricCard(
          Metric(
            label: 'Fleet Rating',
            value: averageRating.toStringAsFixed(1),
            subtitle: subtitle,
            icon: Icons.star,
            color: AppColors.warning,
          ),
        );
      },
    );
  }

  Widget _buildActiveBookingsMetric() {
    return StreamBuilder<QuerySnapshot>(
      stream:
          FirebaseFirestore.instance
              .collection('orders')
              .where(
                'hostId',
                isEqualTo: FirebaseAuth.instance.currentUser?.uid,
              )
              .where('status', whereIn: ['confirmed', 'ongoing'])
              .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildMetricCard(
            Metric(
              label: 'Active Bookings',
              value: '0',
              subtitle: 'Error loading data',
              icon: Icons.schedule,
              color: AppColors.error,
            ),
          );
        }

        if (!snapshot.hasData) {
          return _buildMetricCard(
            Metric(
              label: 'Active Bookings',
              value: '0',
              subtitle: 'Loading...',
              icon: Icons.schedule,
              color: AppColors.info,
            ),
          );
        }

        final count = snapshot.data!.docs.length;
        final subtitle = count > 0 ? 'Currently running' : 'No active bookings';

        return _buildMetricCard(
          Metric(
            label: 'Active Bookings',
            value: count.toString(),
            subtitle: subtitle,
            icon: Icons.schedule,
            color: AppColors.info,
          ),
        );
      },
    );
  }

  Widget _buildFleetSizeMetric() {
    return StreamBuilder<QuerySnapshot>(
      stream:
          FirebaseFirestore.instance
              .collection('cars')
              .where(
                'hostId',
                isEqualTo: FirebaseAuth.instance.currentUser?.uid,
              )
              .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildMetricCard(
            Metric(
              label: 'Fleet Size',
              value: '0',
              subtitle: 'Error loading data',
              icon: Icons.directions_car,
              color: AppColors.error,
            ),
          );
        }

        if (!snapshot.hasData) {
          return _buildMetricCard(
            Metric(
              label: 'Fleet Size',
              value: '0',
              subtitle: 'Loading...',
              icon: Icons.directions_car,
              color: AppColors.primary,
            ),
          );
        }

        final cars = snapshot.data!.docs;
        final activeCars =
            cars.where((doc) {
              final data = doc.data() as Map<String, dynamic>;
              return data['isAvailable'] == true;
            }).length;

        final subtitle =
            cars.isNotEmpty ? '$activeCars active' : 'No cars added';

        return _buildMetricCard(
          Metric(
            label: 'Fleet Size',
            value: cars.length.toString(),
            subtitle: subtitle,
            icon: Icons.directions_car,
            color: AppColors.primary,
          ),
        );
      },
    );
  }

  Widget _buildMetricCard(Metric metric) {
    // Use the new MetricCard widget for consistency and modern look
    return MetricCard(metric: metric);
  }

  Widget _buildCarList({
    required double screenWidth,
    required bool isMobile,
    required bool isTablet,
    required bool isDesktop,
  }) {
    return StreamBuilder<QuerySnapshot>(
      stream:
          FirebaseFirestore.instance
              .collection('cars')
              .where(
                'hostId',
                isEqualTo: FirebaseAuth.instance.currentUser?.uid,
              )
              .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyState();
        }

        final cars =
            snapshot.data!.docs.map((doc) {
              final data = doc.data() as Map<String, dynamic>;
              return PartnerCar.fromFirestore(doc);
            }).toList();

        // Always use a vertical list for car cards (one per row)
        return Column(
          children:
              cars
                  .map(
                    (car) => ModernCarCard(
                      car: car,
                      screenWidth: screenWidth,
                      onTap: () => _navigateToCarDetails(car),
                      onEdit: () => _navigateToCarDetails(car),
                      onDelete: () => _showDeleteConfirmationDialog(car.id),
                      onToggleStatus:
                          () => _updateCarStatus(car.id, !car.isActive),
                    ),
                  )
                  .toList(),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;
        final isMobile = screenWidth < 900;
        final isTablet = screenWidth >= 900 && screenWidth < 1200;
        final isDesktop = screenWidth >= 1200;

        final iconSize =
            isDesktop
                ? 64.0
                : isTablet
                ? 48.0
                : 40.0;
        final padding =
            isDesktop
                ? 40.0
                : isTablet
                ? 32.0
                : 24.0;
        final titleSize =
            isDesktop
                ? 24.0
                : isTablet
                ? 20.0
                : 18.0;
        final subtitleSize =
            isDesktop
                ? 16.0
                : isTablet
                ? 14.0
                : 12.0;

        return Center(
          child: Container(
            padding: EdgeInsets.all(
              (padding is int) ? padding.toDouble() : padding,
            ),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: AppRadius.xlAll,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: EdgeInsets.all((iconSize / 3).toDouble()),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.directions_car_outlined,
                    size: iconSize,
                    color: Theme.of(context).hintColor,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'No Cars Added Yet',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: titleSize,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Start by adding your first luxury vehicle to your fleet',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).hintColor,
                    fontSize: subtitleSize,
                    fontWeight: FontWeight.w400,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                PrimaryButton(
                  text: 'Add Your First Car',
                  onPressed: _navigateToAddCar,
                  icon: Icons.add,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSectionTitle(String title) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;
        final isMobile = screenWidth < 900;
        final isTablet = screenWidth >= 900 && screenWidth < 1200;
        final isDesktop = screenWidth >= 1200;

        final titleSize =
            isDesktop
                ? 20.0
                : isTablet
                ? 18.0
                : 16.0;

        return Text(
          title,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: titleSize,
          ),
        );
      },
    );
  }
}

class PartnerNotificationService {
  static final PartnerNotificationService _instance =
      PartnerNotificationService._internal();
  factory PartnerNotificationService() => _instance;
  PartnerNotificationService._internal();

  final Map<String, String> _lastStatuses = {};
  StreamSubscription<QuerySnapshot>? _bookingListener;

  void start(BuildContext context) {
    final partnerId = FirebaseAuth.instance.currentUser?.uid;
    if (partnerId == null) return;

    _bookingListener?.cancel();
    _bookingListener = FirebaseFirestore.instance
        .collection('bookings')
        .where('hostId', isEqualTo: partnerId)
        .snapshots()
        .listen((snapshot) => _onBookingsUpdate(context, snapshot, partnerId));
  }

  void _onBookingsUpdate(
    BuildContext context,
    QuerySnapshot snapshot,
    String partnerId,
  ) {
    for (final doc in snapshot.docs) {
      final bookingId = doc.id;
      final data = doc.data() as Map<String, dynamic>;
      final status = data['status'] as String? ?? '';
      final prevStatus = _lastStatuses[bookingId];

      String? type;
      String? title;
      String? message;

      if (prevStatus == null && status == 'pending') {
        type = 'new_request';
        title = 'New Booking Request';
        message = 'You have a new booking request!';
      } else if (prevStatus != null && prevStatus != status) {
        switch (status) {
          case 'confirmed':
            type = 'confirmed';
            title = 'Booking Confirmed';
            message = 'A customer has made payment. Booking is now confirmed!';
            break;
          case 'cancelled':
            type = 'cancelled';
            title = 'Booking Cancelled';
            message = 'A booking was cancelled by the customer.';
            break;
          case 'expired':
            type = 'expired';
            title = 'Booking Expired';
            message = 'A booking request expired due to no response.';
            break;
          case 'rejected':
            type = 'rejected';
            title = 'Booking Rejected';
            message = 'A booking was rejected.';
            break;
        }
      }

      if (type != null && title != null && message != null) {
        // Show in-app banner
        showSimpleNotification(
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text(message),
          background: Colors.deepPurple, // Or use your theme color
          duration: const Duration(seconds: 4),
        );

        // Write to Firestore notifications collection
        FirebaseFirestore.instance.collection('notifications').add({
          'userId': partnerId,
          'title': title,
          'message': message,
          'type': type,
          'bookingId': bookingId,
          'createdAt': FieldValue.serverTimestamp(),
          'isRead': false,
        });
      }

      _lastStatuses[bookingId] = status;
    }
  }

  void dispose() {
    _bookingListener?.cancel();
  }
}
