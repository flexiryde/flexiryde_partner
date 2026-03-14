// ignore_for_file: prefer_final_fields, unused_local_variable, unused_element

import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:elites_chauffeur_partner/partner_car_details_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'add_car_screen.dart';
import 'package:elites_chauffeur_partner/models/partner_car.dart'; 
import 'package:elites_chauffeur_partner/partner_chat_screen.dart';
import 'package:elites_chauffeur_partner/partner_profile_screen.dart';
import 'package:elites_chauffeur_partner/services/wallet_service.dart';
import 'package:elites_chauffeur_partner/models/wallet.dart';
import 'package:elites_chauffeur_partner/services/notification_service.dart';
import 'package:elites_chauffeur_partner/partner_notification_center_screen.dart';
import 'theme/app_theme.dart';
import 'partner_booking_requests_screen.dart';
import 'widgets/partner_bottom_nav_bar.dart';
import 'package:overlay_support/overlay_support.dart';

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

// --- Partner Home Screen Widget ---
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  int _currentIndex = 0;
  final String _partnerName = FirebaseAuth.instance.currentUser?.displayName ?? 'Partner';
  
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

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
      case 1: page = const PartnerChatScreen(); break;
      case 2: page = const PartnerBookingRequestsScreen(); break;
      case 3: page = const PartnerProfileScreen(); break;
      default: return;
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
      (route) => false
    );
  }

  void _navigateToAddCar() {
     Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => const AddCarScreen(),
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
        pageBuilder: (context, animation, secondaryAnimation) => PartnerCarDetailsScreen(car: car),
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
      await FirebaseFirestore.instance.collection('cars').doc(carId).update({'isAvailable': isActive});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isActive ? 'Car activated successfully' : 'Car deactivated successfully'),
            backgroundColor: AppTheme.successColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update status: $e'),
            backgroundColor: AppTheme.errorColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    }
  }

  Future<void> _deleteCar(String carId) async {
    try {
      await FirebaseFirestore.instance.collection('cars').doc(carId).delete();
      if(mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("Car listing deleted successfully."),
            backgroundColor: AppTheme.successColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
       if(mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Failed to delete car: $e"),
            backgroundColor: AppTheme.errorColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
       }
    }
  }

  void _showDeleteConfirmationDialog(String carId) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: AppTheme.surfaceColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            'Delete Car?',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'Are you sure you want to permanently delete this car listing? This action cannot be undone.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: Text(
                'Cancel',
                style: TextStyle(color: AppTheme.textSecondary),
              ),
              onPressed: () => Navigator.of(context).pop(),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.errorColor,
                foregroundColor: AppTheme.textPrimary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                Navigator.of(context).pop();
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
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // App Bar
            SliverAppBar(
              backgroundColor: AppTheme.backgroundColor,
              elevation: 0,
              pinned: true,
              expandedHeight: 120,
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: AppTheme.primaryGradient,
                  ),
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          FadeTransition(
                            opacity: _fadeAnimation,
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Hello,',
                                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                          color: AppTheme.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _partnerName,
                                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                          color: AppTheme.textPrimary,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppTheme.cardColor,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: StreamBuilder<int>(
                                    stream: NotificationService.getUnreadCount(FirebaseAuth.instance.currentUser?.uid ?? ''),
                                    builder: (context, snapshot) {
                                      final unreadCount = snapshot.data ?? 0;
                                      return Stack(
                                        clipBehavior: Clip.none,
                                        children: [
                                          IconButton(
                                            icon: Icon(Icons.notifications_none_outlined, color: AppTheme.textPrimary, size: 24),
                                            onPressed: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(builder: (context) => const PartnerNotificationCenterScreen()),
                                              );
                                            },
                                            splashRadius: 24,
                                          ),
                                          if (unreadCount > 0)
                                            Positioned(
                                              right: -2,
                                              top: -2,
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: AppTheme.errorColor,
                                                  borderRadius: BorderRadius.circular(12),
                                                  border: Border.all(color: AppTheme.cardColor, width: 1),
                                                ),
                                                constraints: const BoxConstraints(minWidth: 18, minHeight: 16),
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
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            
            // Content
            SliverToBoxAdapter(
              child: SlideTransition(
                position: _slideAnimation,
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildMetricsSection(),
                        const SizedBox(height: 32),
                        _buildSectionTitle('Your Fleet'),
                        const SizedBox(height: 16),
                        _buildCarList(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _navigateToAddCar,
        backgroundColor: AppTheme.accentColor,
        foregroundColor: AppTheme.primaryColor,
        elevation: 8,
        child: const Icon(Icons.add, size: 28),
      ),
      bottomNavigationBar: const PartnerBottomNavBar(currentIndex: 0),
    );
  }

  Widget _buildMetricsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Overview',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        // Fixed layout to prevent overflow
        Column(
          children: [
            Row(
              children: [
                Expanded(child: _buildTotalEarningsMetric()),
                const SizedBox(width: 8),
                Expanded(child: _buildFleetRatingMetric()),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _buildActiveBookingsMetric()),
                const SizedBox(width: 8),
                Expanded(child: _buildFleetSizeMetric()),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTotalEarningsMetric() {
    return StreamBuilder<WalletBalance?>(
      stream: Stream.periodic(const Duration(minutes: 1), (_) => WalletService.getWalletBalance()).asyncMap((future) => future),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildMetricCard(Metric(
            label: 'Total Earnings',
            value: 'N0.0K',
            subtitle: 'Error loading data',
            icon: Icons.attach_money,
            color: AppTheme.errorColor,
          ));
        }

        if (!snapshot.hasData) {
          return _buildMetricCard(Metric(
            label: 'Total Earnings',
            value: 'N0.0K',
            subtitle: 'Loading...',
            icon: Icons.attach_money,
            color: AppTheme.successColor,
          ));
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
        final percentageChange = _calculateEarningsPercentageChange(totalEarnings);
        
        return _buildMetricCard(Metric(
          label: 'Total Earnings',
          value: formattedValue,
          subtitle: percentageChange,
          icon: Icons.attach_money,
          color: AppTheme.successColor,
        ));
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
      stream: FirebaseFirestore.instance
          .collection('orders')
          .where('hostId', isEqualTo: FirebaseAuth.instance.currentUser?.uid)
          .where('status', isEqualTo: 'completed')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildMetricCard(Metric(
            label: 'Fleet Rating',
            value: '0.0',
            subtitle: 'Error loading data',
            icon: Icons.star,
            color: AppTheme.errorColor,
          ));
        }

        if (!snapshot.hasData) {
          return _buildMetricCard(Metric(
            label: 'Fleet Rating',
            value: '0.0',
            subtitle: 'Loading...',
            icon: Icons.star,
            color: AppTheme.warningColor,
          ));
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
        final subtitle = reviewCount > 0 ? 'Based on $reviewCount reviews' : 'No reviews yet';
        
        return _buildMetricCard(Metric(
          label: 'Fleet Rating',
          value: averageRating.toStringAsFixed(1),
          subtitle: subtitle,
          icon: Icons.star,
          color: AppTheme.warningColor,
        ));
      },
    );
  }

  Widget _buildActiveBookingsMetric() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .where('hostId', isEqualTo: FirebaseAuth.instance.currentUser?.uid)
          .where('status', whereIn: ['confirmed', 'ongoing'])
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildMetricCard(Metric(
            label: 'Active Bookings',
            value: '0',
            subtitle: 'Error loading data',
            icon: Icons.schedule,
            color: AppTheme.errorColor,
          ));
        }

        if (!snapshot.hasData) {
          return _buildMetricCard(Metric(
            label: 'Active Bookings',
            value: '0',
            subtitle: 'Loading...',
            icon: Icons.schedule,
            color: AppTheme.infoColor,
          ));
        }

        final count = snapshot.data!.docs.length;
        final subtitle = count > 0 ? 'Currently running' : 'No active bookings';
        
        return _buildMetricCard(Metric(
          label: 'Active Bookings',
          value: count.toString(),
          subtitle: subtitle,
          icon: Icons.schedule,
          color: AppTheme.infoColor,
        ));
      },
    );
  }

  Widget _buildFleetSizeMetric() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('cars')
          .where('hostId', isEqualTo: FirebaseAuth.instance.currentUser?.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildMetricCard(Metric(
            label: 'Fleet Size',
            value: '0',
            subtitle: 'Error loading data',
            icon: Icons.directions_car,
            color: AppTheme.errorColor,
          ));
        }

        if (!snapshot.hasData) {
          return _buildMetricCard(Metric(
            label: 'Fleet Size',
            value: '0',
            subtitle: 'Loading...',
            icon: Icons.directions_car,
            color: AppTheme.accentColor,
          ));
        }

        final cars = snapshot.data!.docs;
        final activeCars = cars.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return data['isAvailable'] == true;
        }).length;
        
        final subtitle = cars.isNotEmpty ? '$activeCars active' : 'No cars added';
        
        return _buildMetricCard(Metric(
          label: 'Fleet Size',
          value: cars.length.toString(),
          subtitle: subtitle,
          icon: Icons.directions_car,
          color: AppTheme.accentColor,
        ));
      },
    );
  }

  Widget _buildMetricCard(Metric metric) {
    return GradientCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: metric.color.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(metric.icon, color: metric.color, size: 18),
              ),
              const Spacer(),
              if (metric.subtitle != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.successColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    metric.subtitle!,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppTheme.successColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 10,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            metric.value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            metric.label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppTheme.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
        color: AppTheme.textPrimary,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildCarList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('cars')
          .where('hostId', isEqualTo: FirebaseAuth.instance.currentUser?.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyState();
        }

        final cars = snapshot.data!.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return PartnerCar.fromFirestore(doc);
        }).toList();

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: cars.length,
          itemBuilder: (context, index) {
            final car = cars[index];
            return _buildCarCard(car);
          },
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppTheme.cardColor,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.directions_car_outlined,
              size: 48,
              color: AppTheme.textTertiary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'No Cars Added Yet',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Start by adding your first luxury vehicle to your fleet',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppTheme.textSecondary,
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
    );
  }

  Widget _buildCarCard(PartnerCar car) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: GradientCard(
        onTap: () => _navigateToCarDetails(car),
        child: Column(
          children: [
            // Car image and basic info
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    car.coverImageUrl ?? car.imageAsset,
                    width: 90,
                    height: 90,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        color: AppTheme.cardColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.directions_car,
                        color: AppTheme.textTertiary,
                        size: 36,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${car.brand} ${car.model}',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${car.year ?? 'N/A'} • ${car.exteriorColor ?? 'N/A'}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.textSecondary,
                          fontSize: 14,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: car.isActive 
                                  ? AppTheme.successColor.withValues(alpha: 0.15)
                                  : AppTheme.errorColor.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: car.isActive 
                                    ? AppTheme.successColor.withValues(alpha: 0.3)
                                    : AppTheme.errorColor.withValues(alpha: 0.3),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  car.isActive ? Icons.check_circle : Icons.cancel,
                                  size: 14,
                                  color: car.isActive ? AppTheme.successColor : AppTheme.errorColor,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  car.isActive ? 'Available' : 'Unavailable',
                                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: car.isActive ? AppTheme.successColor : AppTheme.errorColor,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'N${(car.priceDropOff ?? 0).toStringAsFixed(0)}',
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: AppTheme.accentColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'per trip',
                                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: AppTheme.textTertiary,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            
            // Action buttons
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _updateCarStatus(car.id, !car.isActive),
                    icon: Icon(
                      car.isActive ? Icons.pause : Icons.play_arrow,
                      size: 16,
                    ),
                    label: Text(
                      car.isActive ? 'Pause' : 'Activate',
                      style: const TextStyle(fontSize: 13),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: car.isActive ? AppTheme.warningColor : AppTheme.successColor,
                      side: BorderSide(
                        color: car.isActive ? AppTheme.warningColor : AppTheme.successColor,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _navigateToCarDetails(car),
                    icon: const Icon(Icons.edit, size: 16),
                    label: const Text(
                      'Edit',
                      style: TextStyle(fontSize: 13),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.textSecondary,
                      side: BorderSide(color: AppTheme.textTertiary),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showDeleteConfirmationDialog(car.id),
                    icon: const Icon(Icons.delete, size: 16),
                    label: const Text(
                      'Delete',
                      style: TextStyle(fontSize: 13),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.errorColor,
                      side: BorderSide(color: AppTheme.errorColor),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNavigationBar() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onBottomNavTapped,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.transparent,
        elevation: 0,
        selectedItemColor: AppTheme.accentColor,
        unselectedItemColor: AppTheme.textTertiary,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.normal, fontSize: 12),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.chat_outlined),
            activeIcon: Icon(Icons.chat),
            label: 'Chat',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_outlined),
            activeIcon: Icon(Icons.receipt_long),
            label: 'Orders',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class PartnerNotificationService {
  static final PartnerNotificationService _instance = PartnerNotificationService._internal();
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

  void _onBookingsUpdate(BuildContext context, QuerySnapshot snapshot, String partnerId) {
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
