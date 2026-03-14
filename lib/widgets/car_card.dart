import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../models/partner_car.dart';
import '../theme/app_theme.dart';
import '../edit_car_screen.dart';

// --- Responsive Breakpoints ---
class ResponsiveBreakpoints {
  static const double mobile = 600;
  static const double tablet = 900;
  static const double desktop = 1200;

  static bool isMobile(double width) => width < mobile;
  static bool isTablet(double width) => width >= mobile && width < tablet;
  static bool isDesktop(double width) => width >= tablet;
}

class CarCard extends StatelessWidget {
  final PartnerCar car;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final VoidCallback onToggleStatus;
  final double screenWidth;

  const CarCard({
    super.key,
    required this.car,
    required this.onTap,
    required this.onDelete,
    required this.onToggleStatus,
    required this.screenWidth,
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.isMobile(screenWidth);
    final isTablet = ResponsiveBreakpoints.isTablet(screenWidth);
    final isDesktop = ResponsiveBreakpoints.isDesktop(screenWidth);

    // Responsive sizing - reduced dimensions
    final imageSize =
        isDesktop
            ? 100.0
            : isTablet
            ? 80.0
            : 70.0;
    final cardPadding =
        isDesktop
            ? 24.0
            : isTablet
            ? 20.0
            : 16.0;
    final infoSpacing =
        isDesktop
            ? 20.0
            : isTablet
            ? 16.0
            : 12.0;
    final actionSpacing =
        isDesktop
            ? 16.0
            : isTablet
            ? 12.0
            : 8.0;
    final cardMargin =
        isDesktop
            ? 24.0
            : isTablet
            ? 20.0
            : 16.0;

    // Responsive text sizes - reduced sizes
    final titleSize =
        isDesktop
            ? 18.sp
            : isTablet
            ? 16.sp
            : 14.sp;
    final subtitleSize =
        isDesktop
            ? 14.sp
            : isTablet
            ? 12.sp
            : 11.sp;
    final priceSize =
        isDesktop
            ? 18.sp
            : isTablet
            ? 16.sp
            : 14.sp;
    final buttonTextSize =
        isDesktop
            ? 14.sp
            : isTablet
            ? 12.sp
            : 11.sp;
    final iconSize =
        isDesktop
            ? 18.sp
            : isTablet
            ? 16.sp
            : 14.sp;

    return Container(
      margin: EdgeInsets.only(bottom: cardMargin),
      child: GradientCard(
        onTap: onTap,
        padding: EdgeInsets.all(cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Car image and basic info
            LayoutBuilder(
              builder: (context, constraints) {
                final availableWidth = constraints.maxWidth;
                final useHorizontalLayout = availableWidth > 500;

                if (useHorizontalLayout) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildCarImage(car, imageSize, isDesktop, isTablet),
                      SizedBox(width: infoSpacing),
                      Expanded(
                        child: _buildCarInfo(
                          context,
                          car,
                          titleSize,
                          subtitleSize,
                          priceSize,
                          isDesktop,
                          isTablet,
                        ),
                      ),
                    ],
                  );
                } else {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: _buildCarImage(
                          car,
                          imageSize,
                          isDesktop,
                          isTablet,
                        ),
                      ),
                      SizedBox(height: infoSpacing),
                      _buildCarInfo(
                        context,
                        car,
                        titleSize,
                        subtitleSize,
                        priceSize,
                        isDesktop,
                        isTablet,
                      ),
                    ],
                  );
                }
              },
            ),
            // Action buttons
            SizedBox(
              height:
                  isDesktop
                      ? 24.h
                      : isTablet
                      ? 20.h
                      : 16.h,
            ),
            _buildActionButtons(
              car,
              actionSpacing,
              buttonTextSize,
              iconSize,
              isDesktop,
              isTablet,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCarImage(
    PartnerCar car,
    double imageSize,
    bool isDesktop,
    bool isTablet,
  ) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12.r),
      child: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Image.network(
          car.coverImageUrl ?? car.imageAsset,
          width: imageSize,
          height: imageSize,
          fit: BoxFit.cover,
          errorBuilder:
              (context, error, stackTrace) => Container(
                width: imageSize,
                height: imageSize,
                decoration: BoxDecoration(
                  color: AppTheme.cardColor,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Icon(
                  Icons.directions_car,
                  color: AppTheme.textTertiary,
                  size:
                      isDesktop
                          ? 32.sp
                          : isTablet
                          ? 28.sp
                          : 24.sp,
                ),
              ),
        ),
      ),
    );
  }

  Widget _buildCarInfo(
    BuildContext context,
    PartnerCar car,
    double titleSize,
    double subtitleSize,
    double priceSize,
    bool isDesktop,
    bool isTablet,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            '${car.brand} ${car.model}',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: titleSize,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        SizedBox(
          height:
              isDesktop
                  ? 8.h
                  : isTablet
                  ? 6.h
                  : 4.h,
        ),
        Text(
          '${car.year ?? 'N/A'} • ${car.exteriorColor ?? 'N/A'}',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppTheme.textSecondary,
            fontSize: subtitleSize,
            fontWeight: FontWeight.w400,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        SizedBox(
          height:
              isDesktop
                  ? 16.h
                  : isTablet
                  ? 12.h
                  : 8.h,
        ),
        Row(
          children: [
            _buildStatusBadge(context, car, isDesktop, isTablet),
            const Spacer(),
            _buildPriceInfo(context, car, priceSize, isDesktop, isTablet),
          ],
        ),
      ],
    );
  }

  Widget _buildStatusBadge(
    BuildContext context,
    PartnerCar car,
    bool isDesktop,
    bool isTablet,
  ) {
    final badgePadding =
        isDesktop
            ? EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h)
            : isTablet
            ? EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h)
            : EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h);
    final iconSize =
        isDesktop
            ? 16.sp
            : isTablet
            ? 14.sp
            : 12.sp;
    final textSize =
        isDesktop
            ? 12.sp
            : isTablet
            ? 11.sp
            : 10.sp;

    return Container(
      padding: badgePadding,
      decoration: BoxDecoration(
        color:
            car.isActive
                ? AppTheme.successColor.withOpacity(0.08)
                : AppTheme.errorColor.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(
          color:
              car.isActive
                  ? AppTheme.successColor.withOpacity(0.2)
                  : AppTheme.errorColor.withOpacity(0.2),
          width: 0.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            car.isActive ? Icons.check_circle : Icons.cancel,
            size: iconSize,
            color: car.isActive ? AppTheme.successColor : AppTheme.errorColor,
          ),
          SizedBox(
            width:
                isDesktop
                    ? 6.w
                    : isTablet
                    ? 5.w
                    : 4.w,
          ),
          Text(
            car.isActive ? 'Available' : 'Unavailable',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: car.isActive ? AppTheme.successColor : AppTheme.errorColor,
              fontWeight: FontWeight.w500,
              fontSize: textSize,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceInfo(
    BuildContext context,
    PartnerCar car,
    double priceSize,
    bool isDesktop,
    bool isTablet,
  ) {
    final subtitleSize =
        isDesktop
            ? 10.sp
            : isTablet
            ? 9.sp
            : 8.sp;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          'N${(car.priceDropOff ?? 0).toStringAsFixed(0)}',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: AppTheme.accentColor,
            fontWeight: FontWeight.w600,
            fontSize: priceSize,
          ),
        ),
        Text(
          'per trip',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: AppTheme.textTertiary,
            fontSize: subtitleSize,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(
    PartnerCar car,
    double actionSpacing,
    double buttonTextSize,
    double iconSize,
    bool isDesktop,
    bool isTablet,
  ) {
    final buttonPadding =
        isDesktop
            ? EdgeInsets.symmetric(vertical: 16.h)
            : isTablet
            ? EdgeInsets.symmetric(vertical: 14.h)
            : EdgeInsets.symmetric(vertical: 12.h);

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;
        final useHorizontalLayout = availableWidth > 600;

        if (useHorizontalLayout) {
          return Row(
            children: [
              Expanded(
                child: _buildActionButton(
                  onPressed: onToggleStatus,
                  icon: car.isActive ? Icons.pause : Icons.play_arrow,
                  label: car.isActive ? 'Pause' : 'Activate',
                  color:
                      car.isActive
                          ? AppTheme.warningColor
                          : AppTheme.successColor,
                  buttonPadding: buttonPadding,
                  buttonTextSize: buttonTextSize,
                  iconSize: iconSize,
                ),
              ),
              SizedBox(width: actionSpacing),
              Expanded(
                child: _buildActionButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => EditCarScreen(car: car),
                      ),
                    );
                  },
                  icon: Icons.edit,
                  label: 'Edit',
                  color: AppTheme.textSecondary,
                  buttonPadding: buttonPadding,
                  buttonTextSize: buttonTextSize,
                  iconSize: iconSize,
                ),
              ),
              SizedBox(width: actionSpacing),
              Expanded(
                child: _buildActionButton(
                  onPressed: onDelete,
                  icon: Icons.delete,
                  label: 'Delete',
                  color: AppTheme.errorColor,
                  buttonPadding: buttonPadding,
                  buttonTextSize: buttonTextSize,
                  iconSize: iconSize,
                ),
              ),
            ],
          );
        } else {
          return Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _buildActionButton(
                      onPressed: onToggleStatus,
                      icon: car.isActive ? Icons.pause : Icons.play_arrow,
                      label: car.isActive ? 'Pause' : 'Activate',
                      color:
                          car.isActive
                              ? AppTheme.warningColor
                              : AppTheme.successColor,
                      buttonPadding: buttonPadding,
                      buttonTextSize: buttonTextSize,
                      iconSize: iconSize,
                    ),
                  ),
                  SizedBox(width: actionSpacing),
                  Expanded(
                    child: _buildActionButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => EditCarScreen(car: car),
                          ),
                        );
                      },
                      icon: Icons.edit,
                      label: 'Edit',
                      color: AppTheme.textSecondary,
                      buttonPadding: buttonPadding,
                      buttonTextSize: buttonTextSize,
                      iconSize: iconSize,
                    ),
                  ),
                ],
              ),
              SizedBox(height: actionSpacing),
              SizedBox(
                width: double.infinity,
                child: _buildActionButton(
                  onPressed: onDelete,
                  icon: Icons.delete,
                  label: 'Delete',
                  color: AppTheme.errorColor,
                  buttonPadding: buttonPadding,
                  buttonTextSize: buttonTextSize,
                  iconSize: iconSize,
                ),
              ),
            ],
          );
        }
      },
    );
  }

  Widget _buildActionButton({
    required VoidCallback onPressed,
    required IconData icon,
    required String label,
    required Color color,
    required EdgeInsets buttonPadding,
    required double buttonTextSize,
    required double iconSize,
  }) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: iconSize),
      label: Text(
        label,
        style: TextStyle(fontSize: buttonTextSize, fontWeight: FontWeight.w500),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color, width: 1.0),
        padding: buttonPadding,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.r)),
      ),
    );
  }
}
