import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'app_theme.dart';

// =============================================================================
// APP BUTTON
// =============================================================================

/// Button variant types
enum AppButtonVariant { primary, secondary, outline, text, ghost }

/// Button size types
enum AppButtonSize { small, medium, large }

/// Premium button widget with multiple variants
class AppButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final AppButtonSize size;
  final bool isLoading;
  final bool isExpanded;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final BorderRadius? borderRadius;
  final bool enableHaptics;

  const AppButton({
    super.key,
    required this.text,
    this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.medium,
    this.isLoading = false,
    this.isExpanded = true,
    this.leadingIcon,
    this.trailingIcon,
    this.backgroundColor,
    this.foregroundColor,
    this.borderRadius,
    this.enableHaptics = true,
  });

  /// Primary button factory
  factory AppButton.primary({
    required String text,
    VoidCallback? onPressed,
    bool isLoading = false,
    IconData? icon,
    bool isExpanded = true,
  }) {
    return AppButton(
      text: text,
      onPressed: onPressed,
      variant: AppButtonVariant.primary,
      isLoading: isLoading,
      leadingIcon: icon,
      isExpanded: isExpanded,
    );
  }

  /// Secondary button factory
  factory AppButton.secondary({
    required String text,
    VoidCallback? onPressed,
    bool isLoading = false,
    IconData? icon,
    bool isExpanded = true,
  }) {
    return AppButton(
      text: text,
      onPressed: onPressed,
      variant: AppButtonVariant.secondary,
      isLoading: isLoading,
      leadingIcon: icon,
      isExpanded: isExpanded,
    );
  }

  /// Outline button factory
  factory AppButton.outline({
    required String text,
    VoidCallback? onPressed,
    bool isLoading = false,
    IconData? icon,
    bool isExpanded = true,
  }) {
    return AppButton(
      text: text,
      onPressed: onPressed,
      variant: AppButtonVariant.outline,
      isLoading: isLoading,
      leadingIcon: icon,
      isExpanded: isExpanded,
    );
  }

  /// Text button factory
  factory AppButton.text({
    required String text,
    VoidCallback? onPressed,
    IconData? icon,
    bool isExpanded = false,
  }) {
    return AppButton(
      text: text,
      onPressed: onPressed,
      variant: AppButtonVariant.text,
      leadingIcon: icon,
      isExpanded: isExpanded,
    );
  }

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: AppDurations.fast);
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(parent: _controller, curve: AppCurves.standard));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details) {
    _controller.forward();
  }

  void _handleTapUp(TapUpDetails details) {
    _controller.reverse();
  }

  void _handleTapCancel() {
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final height = _getHeight();
    final padding = _getPadding();
    final fontSize = _getFontSize();
    final iconSize = _getIconSize();

    final bgColor = widget.backgroundColor ?? _getBackgroundColor(isDark);
    final fgColor = widget.foregroundColor ?? _getForegroundColor(isDark);
    final border = _getBorder(isDark);
    final radius = widget.borderRadius ?? AppRadius.mdAll;

    Widget buttonContent = Row(
      mainAxisSize: widget.isExpanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.leadingIcon != null && !widget.isLoading) ...[
          Icon(widget.leadingIcon, size: iconSize, color: fgColor),
          SizedBox(width: AppSpacing.sm),
        ],
        if (widget.isLoading)
          SizedBox(
            width: iconSize,
            height: iconSize,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(fgColor),
            ),
          )
        else
          Text(
            widget.text,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
              color: fgColor,
              letterSpacing: 0.3,
            ),
          ),
        if (widget.trailingIcon != null && !widget.isLoading) ...[
          SizedBox(width: AppSpacing.sm),
          Icon(widget.trailingIcon, size: iconSize, color: fgColor),
        ],
      ],
    );

    return GestureDetector(
      onTapDown: widget.onPressed != null ? _handleTapDown : null,
      onTapUp: widget.onPressed != null ? _handleTapUp : null,
      onTapCancel: _handleTapCancel,
      onTap:
          widget.onPressed != null && !widget.isLoading
              ? () {
                if (widget.enableHaptics) {
                  HapticFeedback.lightImpact();
                }
                widget.onPressed!();
              }
              : null,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: AnimatedContainer(
          duration: AppDurations.fast,
          height: height,
          width: widget.isExpanded ? double.infinity : null,
          padding: padding,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: radius,
            border: border,
            boxShadow:
                widget.variant == AppButtonVariant.primary &&
                        widget.onPressed != null
                    ? AppShadows.softGlow(AppColors.primary)
                    : null,
          ),
          child: Center(child: buttonContent),
        ),
      ),
    );
  }

  double _getHeight() {
    switch (widget.size) {
      case AppButtonSize.small:
        return AppSizes.buttonHeightSm;
      case AppButtonSize.medium:
        return AppSizes.buttonHeightMd;
      case AppButtonSize.large:
        return AppSizes.buttonHeightLg;
    }
  }

  EdgeInsets _getPadding() {
    switch (widget.size) {
      case AppButtonSize.small:
        return EdgeInsets.symmetric(horizontal: AppSpacing.md);
      case AppButtonSize.medium:
        return EdgeInsets.symmetric(horizontal: AppSpacing.lg);
      case AppButtonSize.large:
        return EdgeInsets.symmetric(horizontal: AppSpacing.xl);
    }
  }

  double _getFontSize() {
    switch (widget.size) {
      case AppButtonSize.small:
        return 13.sp;
      case AppButtonSize.medium:
        return 15.sp;
      case AppButtonSize.large:
        return 17.sp;
    }
  }

  double _getIconSize() {
    switch (widget.size) {
      case AppButtonSize.small:
        return 16.w;
      case AppButtonSize.medium:
        return 20.w;
      case AppButtonSize.large:
        return 24.w;
    }
  }

  Color _getBackgroundColor(bool isDark) {
    if (widget.onPressed == null) {
      return (isDark ? const Color(0xFF2A2A2A) : const Color(0xFFE5E5E5));
    }

    switch (widget.variant) {
      case AppButtonVariant.primary:
        return AppColors.primary;
      case AppButtonVariant.secondary:
        return isDark ? AppColors.darkCard : AppColors.lightSurfaceVariant;
      case AppButtonVariant.outline:
      case AppButtonVariant.text:
      case AppButtonVariant.ghost:
        return Colors.transparent;
    }
  }

  Color _getForegroundColor(bool isDark) {
    if (widget.onPressed == null) {
      return isDark ? AppColors.darkTextDisabled : AppColors.lightTextDisabled;
    }

    switch (widget.variant) {
      case AppButtonVariant.primary:
        return Colors.black;
      case AppButtonVariant.secondary:
        return isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
      case AppButtonVariant.outline:
      case AppButtonVariant.text:
      case AppButtonVariant.ghost:
        return AppColors.primary;
    }
  }

  Border? _getBorder(bool isDark) {
    if (widget.variant == AppButtonVariant.outline) {
      return Border.all(
        color:
            widget.onPressed != null
                ? AppColors.primary
                : (isDark ? AppColors.darkDivider : AppColors.lightDivider),
        width: 1.5,
      );
    }
    if (widget.variant == AppButtonVariant.secondary) {
      return Border.all(
        color: isDark ? AppColors.darkDivider : AppColors.lightDivider,
        width: 1,
      );
    }
    return null;
  }
}

// =============================================================================
// APP TEXT FIELD
// =============================================================================

/// Premium text field with floating label
class AppTextField extends StatefulWidget {
  final String? label;
  final String? hint;
  final String? errorText;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final bool enabled;
  final bool autofocus;
  final int? maxLines;
  final int? maxLength;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final String? Function(String?)? validator;
  final void Function(String)? onChanged;
  final void Function(String)? onSubmitted;
  final FocusNode? focusNode;
  final bool showCounter;

  const AppTextField({
    super.key,
    this.label,
    this.hint,
    this.errorText,
    this.controller,
    this.keyboardType,
    this.textInputAction,
    this.obscureText = false,
    this.enabled = true,
    this.autofocus = false,
    this.maxLines = 1,
    this.maxLength,
    this.prefixIcon,
    this.suffixIcon,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.focusNode,
    this.showCounter = false,
  });

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late FocusNode _focusNode;
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _focusNode = widget.focusNode ?? FocusNode();
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void dispose() {
    if (widget.focusNode == null) {
      _focusNode.dispose();
    }
    super.dispose();
  }

  void _handleFocusChange() {
    setState(() {
      _isFocused = _focusNode.hasFocus;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) ...[
          AnimatedDefaultTextStyle(
            duration: AppDurations.fast,
            style: context.textTheme.titleSmall!.copyWith(
              color: _isFocused ? AppColors.primary : context.textSecondary,
              fontWeight: FontWeight.w500,
            ),
            child: Text(widget.label!),
          ),
          SizedBox(height: AppSpacing.sm),
        ],
        AnimatedContainer(
          duration: AppDurations.fast,
          decoration: BoxDecoration(
            borderRadius: AppRadius.mdAll,
            boxShadow:
                _isFocused
                    ? AppShadows.softGlow(AppColors.primary.withOpacity(0.3))
                    : null,
          ),
          child: TextFormField(
            controller: widget.controller,
            focusNode: _focusNode,
            keyboardType: widget.keyboardType,
            textInputAction: widget.textInputAction,
            obscureText: widget.obscureText,
            enabled: widget.enabled,
            autofocus: widget.autofocus,
            maxLines: widget.maxLines,
            maxLength: widget.maxLength,
            style: context.textTheme.bodyLarge?.copyWith(
              color: context.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: widget.hint,
              prefixIcon: widget.prefixIcon,
              suffixIcon: widget.suffixIcon,
              counterText: widget.showCounter ? null : '',
              errorText: widget.errorText,
            ),
            validator: widget.validator,
            onChanged: widget.onChanged,
            onFieldSubmitted: widget.onSubmitted,
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// APP CARD
// =============================================================================

/// Card variant types
enum AppCardVariant { flat, elevated, outlined, glass }

/// Premium card widget
class AppCard extends StatelessWidget {
  final Widget child;
  final AppCardVariant variant;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final BorderRadius? borderRadius;
  final double? width;
  final double? height;

  const AppCard({
    super.key,
    required this.child,
    this.variant = AppCardVariant.flat,
    this.padding,
    this.margin,
    this.onTap,
    this.backgroundColor,
    this.borderRadius,
    this.width,
    this.height,
  });

  /// Flat card factory
  factory AppCard.flat({
    required Widget child,
    EdgeInsetsGeometry? padding,
    EdgeInsetsGeometry? margin,
    VoidCallback? onTap,
  }) {
    return AppCard(
      variant: AppCardVariant.flat,
      padding: padding,
      margin: margin,
      onTap: onTap,
      child: child,
    );
  }

  /// Elevated card factory
  factory AppCard.elevated({
    required Widget child,
    EdgeInsetsGeometry? padding,
    EdgeInsetsGeometry? margin,
    VoidCallback? onTap,
  }) {
    return AppCard(
      variant: AppCardVariant.elevated,
      padding: padding,
      margin: margin,
      onTap: onTap,
      child: child,
    );
  }

  /// Glass card factory
  factory AppCard.glass({
    required Widget child,
    EdgeInsetsGeometry? padding,
    EdgeInsetsGeometry? margin,
    VoidCallback? onTap,
  }) {
    return AppCard(
      variant: AppCardVariant.glass,
      padding: padding,
      margin: margin,
      onTap: onTap,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final radius = borderRadius ?? AppRadius.lgAll;

    Widget cardContent = Container(
      width: width,
      height: height,
      padding: padding ?? EdgeInsets.all(AppSpacing.md),
      decoration: _getDecoration(isDark, radius),
      child: child,
    );

    if (variant == AppCardVariant.glass) {
      cardContent = ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: cardContent,
        ),
      );
    }

    if (onTap != null) {
      cardContent = GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap!();
        },
        child: cardContent,
      );
    }

    if (margin != null) {
      cardContent = Padding(padding: margin!, child: cardContent);
    }

    return cardContent;
  }

  BoxDecoration _getDecoration(bool isDark, BorderRadius radius) {
    switch (variant) {
      case AppCardVariant.flat:
        return BoxDecoration(
          color:
              backgroundColor ??
              (isDark ? AppColors.darkCard : AppColors.lightCard),
          borderRadius: radius,
        );
      case AppCardVariant.elevated:
        return BoxDecoration(
          color:
              backgroundColor ??
              (isDark
                  ? AppColors.darkCardElevated
                  : AppColors.lightCardElevated),
          borderRadius: radius,
          boxShadow: AppShadows.md(isDark),
        );
      case AppCardVariant.outlined:
        return BoxDecoration(
          color: backgroundColor ?? Colors.transparent,
          borderRadius: radius,
          border: Border.all(
            color: isDark ? AppColors.darkDivider : AppColors.lightDivider,
            width: 1,
          ),
        );
      case AppCardVariant.glass:
        return BoxDecoration(
          gradient: AppColors.glassmorphicGradient(isDark),
          borderRadius: radius,
          border: Border.all(
            color: (isDark ? Colors.white : Colors.black).withOpacity(0.1),
            width: 1,
          ),
        );
    }
  }
}

// =============================================================================
// SKELETON LOADING
// =============================================================================

/// Skeleton loading widget with shimmer effect
class AppSkeleton extends StatefulWidget {
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final bool isCircle;

  const AppSkeleton({
    super.key,
    this.width,
    this.height,
    this.borderRadius,
    this.isCircle = false,
  });

  /// Text skeleton
  factory AppSkeleton.text({double? width, double? height}) {
    return AppSkeleton(
      width: width ?? 100.w,
      height: height ?? 14.h,
      borderRadius: AppRadius.xsAll,
    );
  }

  /// Avatar skeleton
  factory AppSkeleton.avatar({double? size}) {
    return AppSkeleton(
      width: size ?? 40.w,
      height: size ?? 40.w,
      isCircle: true,
    );
  }

  /// Card skeleton
  factory AppSkeleton.card({double? height}) {
    return AppSkeleton(
      width: double.infinity,
      height: height ?? 120.h,
      borderRadius: AppRadius.lgAll,
    );
  }

  @override
  State<AppSkeleton> createState() => _AppSkeletonState();
}

class _AppSkeletonState extends State<AppSkeleton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _animation = Tween<double>(begin: -1.0, end: 2.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine),
    );
    _controller.repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, _) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius:
                widget.isCircle
                    ? BorderRadius.circular(widget.width ?? 40)
                    : widget.borderRadius ?? AppRadius.smAll,
            gradient: LinearGradient(
              colors:
                  isDark
                      ? [
                        const Color(0xFF2A2A2A),
                        const Color(0xFF3A3A3A),
                        const Color(0xFF2A2A2A),
                      ]
                      : [
                        const Color(0xFFE8E8E8),
                        const Color(0xFFF5F5F5),
                        const Color(0xFFE8E8E8),
                      ],
              stops: const [0.0, 0.5, 1.0],
              begin: Alignment(-1.0 + _animation.value, 0),
              end: Alignment(1.0 + _animation.value, 0),
            ),
          ),
        );
      },
    );
  }
}

// =============================================================================
// PULL TO REFRESH
// =============================================================================

/// Custom pull-to-refresh indicator
class AppRefreshIndicator extends StatelessWidget {
  final Widget child;
  final Future<void> Function() onRefresh;
  final Color? color;
  final Color? backgroundColor;

  const AppRefreshIndicator({
    super.key,
    required this.child,
    required this.onRefresh,
    this.color,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;

    return RefreshIndicator(
      onRefresh: () async {
        HapticFeedback.mediumImpact();
        await onRefresh();
      },
      color: color ?? AppColors.primary,
      backgroundColor:
          backgroundColor ??
          (isDark ? AppColors.darkCard : AppColors.lightCard),
      strokeWidth: 2.5,
      displacement: 60,
      child: child,
    );
  }
}

// =============================================================================
// LOADING INDICATOR
// =============================================================================

/// Consistent loading indicator
class AppLoadingIndicator extends StatelessWidget {
  final double? size;
  final Color? color;
  final double strokeWidth;

  const AppLoadingIndicator({
    super.key,
    this.size,
    this.color,
    this.strokeWidth = 2.5,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size ?? AppSizes.loaderMd,
      height: size ?? AppSizes.loaderMd,
      child: CircularProgressIndicator(
        strokeWidth: strokeWidth,
        valueColor: AlwaysStoppedAnimation<Color>(color ?? AppColors.primary),
      ),
    );
  }
}

/// Full screen loading overlay
class AppLoadingOverlay extends StatelessWidget {
  final String? message;

  const AppLoadingOverlay({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;

    return Container(
      color: (isDark ? Colors.black : Colors.white).withOpacity(0.8),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppLoadingIndicator(size: AppSizes.loaderLg),
            if (message != null) ...[
              SizedBox(height: AppSpacing.md),
              Text(
                message!,
                style: context.textTheme.bodyMedium?.copyWith(
                  color: context.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// EMPTY STATE
// =============================================================================

/// Empty state placeholder
class AppEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? description;
  final String? actionLabel;
  final VoidCallback? onAction;

  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.description,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color:
                    context.isDark
                        ? AppColors.darkSurfaceVariant
                        : AppColors.lightSurfaceVariant,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: AppIconSize.xl,
                color: context.textTertiary,
              ),
            ),
            SizedBox(height: AppSpacing.lg),
            Text(
              title,
              style: context.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            if (description != null) ...[
              SizedBox(height: AppSpacing.sm),
              Text(
                description!,
                style: context.textTheme.bodyMedium?.copyWith(
                  color: context.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              SizedBox(height: AppSpacing.lg),
              AppButton(
                text: actionLabel!,
                onPressed: onAction,
                variant: AppButtonVariant.primary,
                isExpanded: false,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// ERROR STATE
// =============================================================================

/// Error state with retry option
class AppErrorState extends StatelessWidget {
  final String? title;
  final String? description;
  final String? retryLabel;
  final VoidCallback? onRetry;
  final IconData? icon;

  const AppErrorState({
    super.key,
    this.title,
    this.description,
    this.retryLabel,
    this.onRetry,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.error.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon ?? Icons.error_outline,
                size: AppIconSize.xl,
                color: AppColors.error,
              ),
            ),
            SizedBox(height: AppSpacing.lg),
            Text(
              title ?? 'Something went wrong',
              style: context.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            if (description != null) ...[
              SizedBox(height: AppSpacing.sm),
              Text(
                description!,
                style: context.textTheme.bodyMedium?.copyWith(
                  color: context.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (onRetry != null) ...[
              SizedBox(height: AppSpacing.lg),
              AppButton(
                text: retryLabel ?? 'Try Again',
                onPressed: onRetry,
                variant: AppButtonVariant.primary,
                isExpanded: false,
                leadingIcon: Icons.refresh,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// STATUS BADGE
// =============================================================================

/// Status badge for displaying status indicators
class AppStatusBadge extends StatelessWidget {
  final String label;
  final Color? color;
  final Color? backgroundColor;
  final IconData? icon;
  final bool isSmall;

  const AppStatusBadge({
    super.key,
    required this.label,
    this.color,
    this.backgroundColor,
    this.icon,
    this.isSmall = false,
  });

  /// Success badge
  factory AppStatusBadge.success(String label, {bool isSmall = false}) {
    return AppStatusBadge(
      label: label,
      color: AppColors.successDark,
      backgroundColor: AppColors.success.withOpacity(0.15),
      isSmall: isSmall,
    );
  }

  /// Error badge
  factory AppStatusBadge.error(String label, {bool isSmall = false}) {
    return AppStatusBadge(
      label: label,
      color: AppColors.errorDark,
      backgroundColor: AppColors.error.withOpacity(0.15),
      isSmall: isSmall,
    );
  }

  /// Warning badge
  factory AppStatusBadge.warning(String label, {bool isSmall = false}) {
    return AppStatusBadge(
      label: label,
      color: AppColors.warningDark,
      backgroundColor: AppColors.warning.withOpacity(0.15),
      isSmall: isSmall,
    );
  }

  /// Info badge
  factory AppStatusBadge.info(String label, {bool isSmall = false}) {
    return AppStatusBadge(
      label: label,
      color: AppColors.infoDark,
      backgroundColor: AppColors.info.withOpacity(0.15),
      isSmall: isSmall,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isSmall ? AppSpacing.sm : AppSpacing.smd,
        vertical: isSmall ? AppSpacing.xxs : AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.primary.withOpacity(0.15),
        borderRadius: AppRadius.fullAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: isSmall ? 12.w : 14.w,
              color: color ?? AppColors.primary,
            ),
            SizedBox(width: AppSpacing.xxs),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: isSmall ? 10.sp : 12.sp,
              fontWeight: FontWeight.w600,
              color: color ?? AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// DIVIDER
// =============================================================================

/// Custom divider with optional label
class AppDivider extends StatelessWidget {
  final String? label;
  final double? thickness;
  final double? indent;
  final double? endIndent;

  const AppDivider({
    super.key,
    this.label,
    this.thickness,
    this.indent,
    this.endIndent,
  });

  @override
  Widget build(BuildContext context) {
    if (label == null) {
      return Divider(
        thickness: thickness ?? 1,
        indent: indent,
        endIndent: endIndent,
        color: context.dividerColor,
      );
    }

    return Row(
      children: [
        Expanded(
          child: Divider(
            thickness: thickness ?? 1,
            indent: indent,
            color: context.dividerColor,
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Text(
            label!,
            style: context.textTheme.labelMedium?.copyWith(
              color: context.textTertiary,
            ),
          ),
        ),
        Expanded(
          child: Divider(
            thickness: thickness ?? 1,
            endIndent: endIndent,
            color: context.dividerColor,
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// AVATAR
// =============================================================================

/// User avatar widget
class AppAvatar extends StatelessWidget {
  final String? imageUrl;
  final String? name;
  final double size;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final VoidCallback? onTap;
  final bool showBorder;
  final Color? borderColor;

  const AppAvatar({
    super.key,
    this.imageUrl,
    this.name,
    this.size = 40,
    this.backgroundColor,
    this.foregroundColor,
    this.onTap,
    this.showBorder = false,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final initials = _getInitials(name);

    Widget avatar = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: backgroundColor ?? AppColors.primary.withOpacity(0.2),
        border:
            showBorder
                ? Border.all(color: borderColor ?? AppColors.primary, width: 2)
                : null,
        image:
            imageUrl != null
                ? DecorationImage(
                  image: NetworkImage(imageUrl!),
                  fit: BoxFit.cover,
                )
                : null,
      ),
      child:
          imageUrl == null
              ? Center(
                child: Text(
                  initials,
                  style: TextStyle(
                    fontSize: size * 0.4,
                    fontWeight: FontWeight.w600,
                    color: foregroundColor ?? AppColors.primary,
                  ),
                ),
              )
              : null,
    );

    if (onTap != null) {
      avatar = GestureDetector(onTap: onTap, child: avatar);
    }

    return avatar;
  }

  String _getInitials(String? name) {
    if (name == null || name.isEmpty) return 'U';
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return name[0].toUpperCase();
  }
}
