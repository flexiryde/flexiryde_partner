import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../models/driver.dart';
import '../services/driver_service.dart';
import '../theme/app_theme.dart';
import '../theme/app_widgets.dart';
import 'add_edit_driver_screen.dart';

class DriverManagementScreen extends StatefulWidget {
  const DriverManagementScreen({super.key});

  @override
  State<DriverManagementScreen> createState() => _DriverManagementScreenState();
}

class _DriverManagementScreenState extends State<DriverManagementScreen> {
  final String _partnerId = FirebaseAuth.instance.currentUser?.uid ?? '';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'Driver Management',
          style: Theme.of(
            context,
          ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: AppSpacing.md),
              Text(
                'Your Fleet Drivers',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              SizedBox(height: AppSpacing.sm),
              Text(
                'Manage your drivers, their verification status, and credentials.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color:
                      isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                ),
              ),
              SizedBox(height: AppSpacing.lg),
              Expanded(
                child: StreamBuilder<List<Driver>>(
                  stream: DriverService.getDriversForPartner(_partnerId),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return ListView.separated(
                        itemCount: 4,
                        separatorBuilder:
                            (_, __) => SizedBox(height: AppSpacing.md),
                        itemBuilder:
                            (context, index) => AppSkeleton.card(height: 100),
                      );
                    }

                    if (snapshot.hasError) {
                      return Center(
                        child: Text(
                          'Error loading drivers: ${snapshot.error}',
                          style: TextStyle(color: AppColors.error),
                        ),
                      );
                    }

                    final drivers = snapshot.data ?? [];

                    if (drivers.isEmpty) {
                      return _buildEmptyState(context, isDark);
                    }

                    return ListView.separated(
                      padding: EdgeInsets.only(bottom: AppSpacing.xxl * 2),
                      itemCount: drivers.length,
                      separatorBuilder:
                          (context, index) => SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, index) {
                        return _buildDriverCard(
                          context,
                          drivers[index],
                          isDark,
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.black,
        onPressed: () {
          HapticFeedback.lightImpact();
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AddEditDriverScreen(),
            ),
          );
        },
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text(
          'Add Driver',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(AppSpacing.xl),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.directions_car_outlined,
              size: 64,
              color:
                  isDark
                      ? AppColors.darkTextTertiary
                      : AppColors.lightTextTertiary,
            ),
          ),
          SizedBox(height: AppSpacing.lg),
          Text(
            'No Drivers Yet',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          SizedBox(height: AppSpacing.sm),
          Text(
            'Add drivers to assign them to upcoming bookings.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color:
                  isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDriverCard(BuildContext context, Driver driver, bool isDark) {
    Color getStatusColor() {
      if (!driver.isActive) return AppColors.error;
      switch (driver.statusColor) {
        case 'green':
          return AppColors.success;
        case 'orange':
          return AppColors.warning;
        case 'red':
          return AppColors.error;
        default:
          return isDark
              ? AppColors.darkTextSecondary
              : AppColors.lightTextSecondary;
      }
    }

    return AppCard.elevated(
      padding: EdgeInsets.all(AppSpacing.md),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddEditDriverScreen(driver: driver),
            ),
          );
        },
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Row(
          children: [
            // Driver Avatar
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color:
                    (isDark
                        ? AppColors.darkBackground
                        : AppColors.lightBackground),
                image:
                    driver.profilePictureUrl?.isNotEmpty == true
                        ? DecorationImage(
                          image: NetworkImage(driver.profilePictureUrl!),
                          fit: BoxFit.cover,
                        )
                        : null,
                border: Border.all(
                  color:
                      isDark
                          ? AppColors.darkTextTertiary.withOpacity(0.3)
                          : AppColors.lightTextTertiary.withOpacity(0.3),
                ),
              ),
              child:
                  driver.profilePictureUrl?.isEmpty ?? true
                      ? Icon(
                        Icons.person,
                        color:
                            isDark
                                ? AppColors.darkTextTertiary
                                : AppColors.lightTextTertiary,
                        size: 28,
                      )
                      : null,
            ),
            SizedBox(width: AppSpacing.md),

            // Driver Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    driver.fullName,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    driver.phoneNumber,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color:
                          isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                    ),
                  ),
                  SizedBox(height: 6),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: getStatusColor().withOpacity(0.1),
                          borderRadius: BorderRadius.circular(AppRadius.xs),
                          border: Border.all(
                            color: getStatusColor().withOpacity(0.5),
                          ),
                        ),
                        child: Text(
                          driver.isActive
                              ? driver.statusDisplayName
                              : 'Inactive',
                          style: TextStyle(
                            color: getStatusColor(),
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      SizedBox(width: AppSpacing.sm),
                      Text(
                        'Joined ${DateFormat('MMM yyyy').format(driver.createdAt)}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color:
                              isDark
                                  ? AppColors.darkTextTertiary
                                  : AppColors.lightTextTertiary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            Icon(
              Icons.chevron_right,
              color:
                  isDark
                      ? AppColors.darkTextTertiary
                      : AppColors.lightTextTertiary,
            ),
          ],
        ),
      ),
    );
  }
}
