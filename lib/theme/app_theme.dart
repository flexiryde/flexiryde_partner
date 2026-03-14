import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// FlexiRyde Partner App Theme System
///
/// A comprehensive design system inspired by Uber's premium aesthetic:
/// - Clean, minimal UI with generous whitespace
/// - Bold typography with clear hierarchy
/// - Subtle shadows and glassmorphism effects
/// - Smooth micro-animations
/// - Full light/dark mode support
/// - Responsive design utilities

// =============================================================================
// COLOR SYSTEM
// =============================================================================

/// Semantic color tokens for the app
class AppColors {
  AppColors._();

  // ---------------------------------------------------------------------------
  // BRAND COLORS
  // ---------------------------------------------------------------------------

  /// Primary brand color - Golden accent
  static const Color primary = Color(0xFFFFD700);
  static const Color primaryDark = Color(0xFFFFC107);
  static const Color primaryLight = Color(0xFFFFE44D);

  // ---------------------------------------------------------------------------
  // DARK THEME COLORS
  // ---------------------------------------------------------------------------

  static const Color darkBackground = Color(0xFF000000);
  static const Color darkSurface = Color(0xFF121212);
  static const Color darkSurfaceVariant = Color(0xFF1E1E1E);
  static const Color darkCard = Color(0xFF1A1A1A);
  static const Color darkCardElevated = Color(0xFF242424);
  static const Color darkDivider = Color(0xFF2C2C2C);
  static const Color darkOverlay = Color(0x80000000);

  static const Color darkTextPrimary = Color(0xFFFFFFFF);
  static const Color darkTextSecondary = Color(0xFFB3B3B3);
  static const Color darkTextTertiary = Color(0xFF757575);
  static const Color darkTextDisabled = Color(0xFF4A4A4A);

  // ---------------------------------------------------------------------------
  // LIGHT THEME COLORS
  // ---------------------------------------------------------------------------

  static const Color lightBackground = Color(0xFFF8F9FA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceVariant = Color(0xFFF0F2F5);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightCardElevated = Color(0xFFFFFFFF);
  static const Color lightDivider = Color(0xFFE8E8E8);
  static const Color lightOverlay = Color(0x40000000);

  static const Color lightTextPrimary = Color(0xFF1A1A1A);
  static const Color lightTextSecondary = Color(0xFF6B7280);
  static const Color lightTextTertiary = Color(0xFF9CA3AF);
  static const Color lightTextDisabled = Color(0xFFD1D5DB);

  // ---------------------------------------------------------------------------
  // SEMANTIC COLORS (Same for both themes)
  // ---------------------------------------------------------------------------

  static const Color success = Color(0xFF22C55E);
  static const Color successLight = Color(0xFF86EFAC);
  static const Color successDark = Color(0xFF16A34A);

  static const Color error = Color(0xFFEF4444);
  static const Color errorLight = Color(0xFFFCA5A5);
  static const Color errorDark = Color(0xFFDC2626);

  static const Color warning = Color(0xFFF59E0B);
  static const Color warningLight = Color(0xFFFCD34D);
  static const Color warningDark = Color(0xFFD97706);

  static const Color info = Color(0xFF3B82F6);
  static const Color infoLight = Color(0xFF93C5FD);
  static const Color infoDark = Color(0xFF2563EB);

  // ---------------------------------------------------------------------------
  // GRADIENT DEFINITIONS
  // ---------------------------------------------------------------------------

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFFFFD700), Color(0xFFFFA000)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient darkGradient = LinearGradient(
    colors: [Color(0xFF1A1A1A), Color(0xFF000000)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient lightGradient = LinearGradient(
    colors: [Color(0xFFFFFFFF), Color(0xFFF8F9FA)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static LinearGradient shimmerGradient(bool isDark) => LinearGradient(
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
    begin: const Alignment(-1.0, -0.3),
    end: const Alignment(1.0, 0.3),
  );

  static LinearGradient glassmorphicGradient(bool isDark) => LinearGradient(
    colors:
        isDark
            ? [Colors.white.withOpacity(0.1), Colors.white.withOpacity(0.05)]
            : [Colors.white.withOpacity(0.8), Colors.white.withOpacity(0.6)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

// =============================================================================
// SPACING SYSTEM
// =============================================================================

/// Consistent spacing values using 4-point grid system
class AppSpacing {
  AppSpacing._();

  /// 2.w - Micro spacing
  static double get xxs => 2.w;

  /// 4.w - Extra extra small
  static double get xs => 4.w;

  /// 8.w - Extra small
  static double get sm => 8.w;

  /// 12.w - Small medium
  static double get smd => 12.w;

  /// 16.w - Medium
  static double get md => 16.w;

  /// 20.w - Medium large
  static double get mlg => 20.w;

  /// 24.w - Large
  static double get lg => 24.w;

  /// 32.w - Extra large
  static double get xl => 32.w;

  /// 40.w - Extra extra large
  static double get xxl => 40.w;

  /// 48.w - Huge
  static double get xxxl => 48.w;

  /// 64.w - Massive
  static double get huge => 64.w;
}

// =============================================================================
// ICON SIZES
// =============================================================================

/// Consistent icon sizes
class AppIconSize {
  AppIconSize._();

  /// 12.w - Micro
  static double get micro => 12.w;

  /// 16.w - Extra small
  static double get xs => 16.w;

  /// 20.w - Small
  static double get sm => 20.w;

  /// 24.w - Medium (default)
  static double get md => 24.w;

  /// 28.w - Medium large
  static double get mlg => 28.w;

  /// 32.w - Large
  static double get lg => 32.w;

  /// 40.w - Extra large
  static double get xl => 40.w;

  /// 48.w - Extra extra large
  static double get xxl => 48.w;

  /// 64.w - Huge
  static double get huge => 64.w;
}

// =============================================================================
// BORDER RADIUS
// =============================================================================

/// Consistent border radius values
class AppRadius {
  AppRadius._();

  /// 4.r - Extra small
  static double get xs => 4.r;

  /// 8.r - Small
  static double get sm => 8.r;

  /// 12.r - Medium
  static double get md => 12.r;

  /// 16.r - Large
  static double get lg => 16.r;

  /// 20.r - Extra large
  static double get xl => 20.r;

  /// 24.r - Extra extra large
  static double get xxl => 24.r;

  /// 32.r - Huge
  static double get huge => 32.r;

  /// 999.r - Full/Circular
  static double get full => 999.r;

  // Pre-built BorderRadius objects
  static BorderRadius get xsAll => BorderRadius.circular(xs);
  static BorderRadius get smAll => BorderRadius.circular(sm);
  static BorderRadius get mdAll => BorderRadius.circular(md);
  static BorderRadius get lgAll => BorderRadius.circular(lg);
  static BorderRadius get xlAll => BorderRadius.circular(xl);
  static BorderRadius get xxlAll => BorderRadius.circular(xxl);
  static BorderRadius get fullAll => BorderRadius.circular(full);
}

// =============================================================================
// SHADOWS
// =============================================================================

/// Consistent shadow definitions
class AppShadows {
  AppShadows._();

  static List<BoxShadow> get none => [];

  static List<BoxShadow> sm(bool isDark) => [
    BoxShadow(
      color:
          isDark
              ? Colors.black.withOpacity(0.3)
              : Colors.black.withOpacity(0.08),
      blurRadius: 4,
      offset: const Offset(0, 2),
    ),
  ];

  static List<BoxShadow> md(bool isDark) => [
    BoxShadow(
      color:
          isDark
              ? Colors.black.withOpacity(0.4)
              : Colors.black.withOpacity(0.12),
      blurRadius: 8,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> lg(bool isDark) => [
    BoxShadow(
      color:
          isDark
              ? Colors.black.withOpacity(0.5)
              : Colors.black.withOpacity(0.16),
      blurRadius: 16,
      offset: const Offset(0, 8),
    ),
  ];

  static List<BoxShadow> xl(bool isDark) => [
    BoxShadow(
      color:
          isDark
              ? Colors.black.withOpacity(0.6)
              : Colors.black.withOpacity(0.2),
      blurRadius: 24,
      offset: const Offset(0, 12),
    ),
  ];

  static List<BoxShadow> glow(Color color) => [
    BoxShadow(color: color.withOpacity(0.4), blurRadius: 20, spreadRadius: 2),
  ];

  static List<BoxShadow> softGlow(Color color) => [
    BoxShadow(color: color.withOpacity(0.25), blurRadius: 12, spreadRadius: 0),
  ];
}

// =============================================================================
// ANIMATION DURATIONS
// =============================================================================

/// Consistent animation durations
class AppDurations {
  AppDurations._();

  /// 100ms - Micro interactions
  static const Duration fastest = Duration(milliseconds: 100);

  /// 150ms - Quick feedback
  static const Duration fast = Duration(milliseconds: 150);

  /// 200ms - Standard
  static const Duration normal = Duration(milliseconds: 200);

  /// 300ms - Medium
  static const Duration medium = Duration(milliseconds: 300);

  /// 400ms - Slow
  static const Duration slow = Duration(milliseconds: 400);

  /// 500ms - Slower
  static const Duration slower = Duration(milliseconds: 500);

  /// 600ms - Page transitions
  static const Duration pageTransition = Duration(milliseconds: 600);

  /// 800ms - Emphasis
  static const Duration emphasis = Duration(milliseconds: 800);

  /// 1000ms - Long
  static const Duration long = Duration(milliseconds: 1000);

  /// 1500ms - Very long (splash, etc.)
  static const Duration veryLong = Duration(milliseconds: 1500);
}

// =============================================================================
// ANIMATION CURVES
// =============================================================================

/// Consistent animation curves
class AppCurves {
  AppCurves._();

  /// Standard easing for most animations
  static const Curve standard = Curves.easeInOut;

  /// For elements entering the screen
  static const Curve enter = Curves.easeOutCubic;

  /// For elements leaving the screen
  static const Curve exit = Curves.easeInCubic;

  /// For emphasis/bounce effects
  static const Curve bounce = Curves.elasticOut;

  /// For smooth deceleration
  static const Curve decelerate = Curves.decelerate;

  /// For spring-like animations
  static const Curve spring = Curves.easeOutBack;

  /// For sharp, snappy transitions
  static const Curve sharp = Curves.easeOutQuart;
}

// =============================================================================
// RESPONSIVE BREAKPOINTS
// =============================================================================

/// Responsive breakpoints and utilities
class AppResponsive {
  AppResponsive._();

  /// Mobile breakpoint (< 600)
  static const double mobileBreakpoint = 600;

  /// Tablet breakpoint (600 - 900)
  static const double tabletBreakpoint = 900;

  /// Desktop breakpoint (> 900)
  static const double desktopBreakpoint = 1200;

  /// Check if current screen is mobile
  static bool isMobile(BuildContext context) {
    return MediaQuery.of(context).size.width < mobileBreakpoint;
  }

  /// Check if current screen is tablet
  static bool isTablet(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return width >= mobileBreakpoint && width < tabletBreakpoint;
  }

  /// Check if current screen is desktop
  static bool isDesktop(BuildContext context) {
    return MediaQuery.of(context).size.width >= tabletBreakpoint;
  }

  /// Check if current orientation is landscape
  static bool isLandscape(BuildContext context) {
    return MediaQuery.of(context).orientation == Orientation.landscape;
  }

  /// Get horizontal padding based on screen size
  static EdgeInsets screenPadding(BuildContext context) {
    if (isDesktop(context)) {
      return EdgeInsets.symmetric(horizontal: AppSpacing.xxl);
    } else if (isTablet(context)) {
      return EdgeInsets.symmetric(horizontal: AppSpacing.xl);
    }
    return EdgeInsets.symmetric(horizontal: AppSpacing.md);
  }

  /// Get horizontal padding value only
  static double horizontalPadding(BuildContext context) {
    if (isDesktop(context)) return AppSpacing.xxl;
    if (isTablet(context)) return AppSpacing.xl;
    return AppSpacing.md;
  }

  /// Get form maximum width based on screen
  static double formMaxWidth(BuildContext context) {
    if (isDesktop(context)) return 600.w;
    if (isTablet(context)) return 500.w;
    return double.infinity;
  }

  /// Get card maximum width based on screen
  static double cardMaxWidth(BuildContext context) {
    if (isDesktop(context)) return 400.w;
    if (isTablet(context)) return 350.w;
    return double.infinity;
  }

  /// Get grid column count based on screen
  static int gridColumns(BuildContext context) {
    if (isDesktop(context)) return 3;
    if (isTablet(context)) return 2;
    return 1;
  }
}

// =============================================================================
// COMPONENT SIZES
// =============================================================================

/// Standard component sizes
class AppSizes {
  AppSizes._();

  /// Button heights
  static double get buttonHeightSm => 36.h;
  static double get buttonHeightMd => 48.h;
  static double get buttonHeightLg => 56.h;

  /// Input field heights
  static double get inputHeightSm => 40.h;
  static double get inputHeightMd => 52.h;
  static double get inputHeightLg => 60.h;

  /// Avatar sizes
  static double get avatarXs => 24.w;
  static double get avatarSm => 32.w;
  static double get avatarMd => 40.w;
  static double get avatarLg => 56.w;
  static double get avatarXl => 80.w;
  static double get avatarXxl => 120.w;

  /// Card heights
  static double get cardHeightSm => 80.h;
  static double get cardHeightMd => 120.h;
  static double get cardHeightLg => 180.h;

  /// Bottom nav bar height
  static double get bottomNavHeight => 72.h;

  /// App bar height
  static double get appBarHeight => 56.h;

  /// Minimum touch target
  static double get minTouchTarget => 44.w;

  /// Loader sizes
  static double get loaderSm => 16.w;
  static double get loaderMd => 24.w;
  static double get loaderLg => 40.w;
}

// =============================================================================
// MAIN APP THEME CLASS
// =============================================================================

/// Main theme configuration class
class AppTheme {
  AppTheme._();

  // Font family
  static const String fontFamily = 'Inter';

  // ---------------------------------------------------------------------------
  // TEXT THEME
  // ---------------------------------------------------------------------------

  static TextTheme _buildTextTheme(Color textPrimary, Color textSecondary) {
    return TextTheme(
      // Display styles
      displayLarge: TextStyle(
        fontSize: 32.sp,
        fontWeight: FontWeight.bold,
        color: textPrimary,
        letterSpacing: -0.5,
        height: 1.2,
      ),
      displayMedium: TextStyle(
        fontSize: 28.sp,
        fontWeight: FontWeight.bold,
        color: textPrimary,
        letterSpacing: -0.25,
        height: 1.25,
      ),
      displaySmall: TextStyle(
        fontSize: 24.sp,
        fontWeight: FontWeight.w600,
        color: textPrimary,
        height: 1.3,
      ),

      // Headline styles
      headlineLarge: TextStyle(
        fontSize: 22.sp,
        fontWeight: FontWeight.w600,
        color: textPrimary,
        height: 1.3,
      ),
      headlineMedium: TextStyle(
        fontSize: 20.sp,
        fontWeight: FontWeight.w600,
        color: textPrimary,
        height: 1.35,
      ),
      headlineSmall: TextStyle(
        fontSize: 18.sp,
        fontWeight: FontWeight.w600,
        color: textPrimary,
        height: 1.4,
      ),

      // Title styles
      titleLarge: TextStyle(
        fontSize: 16.sp,
        fontWeight: FontWeight.w600,
        color: textPrimary,
        height: 1.4,
      ),
      titleMedium: TextStyle(
        fontSize: 14.sp,
        fontWeight: FontWeight.w500,
        color: textPrimary,
        height: 1.4,
      ),
      titleSmall: TextStyle(
        fontSize: 12.sp,
        fontWeight: FontWeight.w500,
        color: textSecondary,
        height: 1.4,
      ),

      // Body styles
      bodyLarge: TextStyle(
        fontSize: 16.sp,
        fontWeight: FontWeight.normal,
        color: textPrimary,
        height: 1.5,
      ),
      bodyMedium: TextStyle(
        fontSize: 14.sp,
        fontWeight: FontWeight.normal,
        color: textPrimary,
        height: 1.5,
      ),
      bodySmall: TextStyle(
        fontSize: 12.sp,
        fontWeight: FontWeight.normal,
        color: textSecondary,
        height: 1.5,
      ),

      // Label styles
      labelLarge: TextStyle(
        fontSize: 14.sp,
        fontWeight: FontWeight.w500,
        color: textPrimary,
        height: 1.4,
        letterSpacing: 0.1,
      ),
      labelMedium: TextStyle(
        fontSize: 12.sp,
        fontWeight: FontWeight.w500,
        color: textSecondary,
        height: 1.4,
        letterSpacing: 0.25,
      ),
      labelSmall: TextStyle(
        fontSize: 10.sp,
        fontWeight: FontWeight.w500,
        color: textSecondary,
        height: 1.4,
        letterSpacing: 0.4,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // BUTTON STYLES
  // ---------------------------------------------------------------------------

  static ButtonStyle _primaryButtonStyle(ColorScheme colorScheme) {
    return ElevatedButton.styleFrom(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.black,
      elevation: 0,
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      minimumSize: Size(double.infinity, AppSizes.buttonHeightMd),
      shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
      textStyle: TextStyle(
        fontSize: 16.sp,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
      ),
    );
  }

  // ignore: unused_element
  static ButtonStyle _secondaryButtonStyle(
    ColorScheme colorScheme,
    bool isDark,
  ) {
    return ElevatedButton.styleFrom(
      backgroundColor: Colors.transparent,
      foregroundColor:
          isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
      elevation: 0,
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      minimumSize: Size(double.infinity, AppSizes.buttonHeightMd),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.mdAll,
        side: BorderSide(
          color: isDark ? AppColors.darkDivider : AppColors.lightDivider,
          width: 1.5,
        ),
      ),
      textStyle: TextStyle(
        fontSize: 16.sp,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
      ),
    );
  }

  static ButtonStyle _outlineButtonStyle(ColorScheme colorScheme) {
    return OutlinedButton.styleFrom(
      foregroundColor: AppColors.primary,
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      minimumSize: Size(double.infinity, AppSizes.buttonHeightMd),
      side: const BorderSide(color: AppColors.primary, width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
      textStyle: TextStyle(
        fontSize: 16.sp,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
      ),
    );
  }

  static ButtonStyle _textButtonStyle(ColorScheme colorScheme) {
    return TextButton.styleFrom(
      foregroundColor: AppColors.primary,
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      minimumSize: Size(0, AppSizes.buttonHeightSm),
      shape: RoundedRectangleBorder(borderRadius: AppRadius.smAll),
      textStyle: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600),
    );
  }

  // ---------------------------------------------------------------------------
  // INPUT DECORATION
  // ---------------------------------------------------------------------------

  static InputDecorationTheme _inputDecorationTheme(bool isDark) {
    final fillColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final borderColor = isDark ? AppColors.darkDivider : AppColors.lightDivider;
    final hintColor =
        isDark ? AppColors.darkTextTertiary : AppColors.lightTextTertiary;

    return InputDecorationTheme(
      filled: true,
      fillColor: fillColor,
      contentPadding: EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      border: OutlineInputBorder(
        borderRadius: AppRadius.mdAll,
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: AppRadius.mdAll,
        borderSide: BorderSide(color: borderColor, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: AppRadius.mdAll,
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: AppRadius.mdAll,
        borderSide: const BorderSide(color: AppColors.error, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: AppRadius.mdAll,
        borderSide: const BorderSide(color: AppColors.error, width: 2),
      ),
      hintStyle: TextStyle(
        color: hintColor,
        fontSize: 14.sp,
        fontWeight: FontWeight.normal,
      ),
      labelStyle: TextStyle(
        color:
            isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
        fontSize: 14.sp,
        fontWeight: FontWeight.w500,
      ),
      errorStyle: TextStyle(color: AppColors.error, fontSize: 12.sp),
    );
  }

  // ---------------------------------------------------------------------------
  // DARK THEME
  // ---------------------------------------------------------------------------

  static ThemeData get darkTheme {
    final colorScheme = ColorScheme.dark(
      primary: AppColors.primary,
      primaryContainer: AppColors.primaryDark,
      secondary: AppColors.primary,
      secondaryContainer: AppColors.primaryDark,
      surface: AppColors.darkSurface,
      error: AppColors.error,
      onPrimary: Colors.black,
      onSecondary: Colors.black,
      onSurface: AppColors.darkTextPrimary,
      onError: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: fontFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.darkBackground,
      cardColor: AppColors.darkCard,
      dividerColor: AppColors.darkDivider,

      // Text theme
      textTheme: _buildTextTheme(
        AppColors.darkTextPrimary,
        AppColors.darkTextSecondary,
      ),

      // App bar
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        titleTextStyle: TextStyle(
          fontSize: 18.sp,
          fontWeight: FontWeight.w600,
          color: AppColors.darkTextPrimary,
          fontFamily: fontFamily,
        ),
        iconTheme: const IconThemeData(color: AppColors.darkTextPrimary),
      ),

      // Buttons
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: _primaryButtonStyle(colorScheme),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: _outlineButtonStyle(colorScheme),
      ),
      textButtonTheme: TextButtonThemeData(
        style: _textButtonStyle(colorScheme),
      ),

      // Input
      inputDecorationTheme: _inputDecorationTheme(true),

      // Card
      cardTheme: CardThemeData(
        color: AppColors.darkCard,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
        margin: EdgeInsets.zero,
      ),

      // Bottom navigation
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: AppColors.darkSurface,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.darkTextTertiary,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedLabelStyle: TextStyle(
          fontSize: 12.sp,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: TextStyle(
          fontSize: 12.sp,
          fontWeight: FontWeight.normal,
        ),
      ),

      // FAB
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.black,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
      ),

      // Divider
      dividerTheme: const DividerThemeData(
        color: AppColors.darkDivider,
        thickness: 1,
        space: 1,
      ),

      // Checkbox
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.primary;
          }
          return Colors.transparent;
        }),
        checkColor: WidgetStateProperty.all(Colors.black),
        side: const BorderSide(color: AppColors.darkTextTertiary, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),

      // Switch
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.primary;
          }
          return AppColors.darkTextTertiary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.primary.withOpacity(0.3);
          }
          return AppColors.darkDivider;
        }),
      ),

      // Progress indicator
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: AppColors.darkDivider,
      ),

      // Snackbar
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.darkCardElevated,
        contentTextStyle: TextStyle(
          color: AppColors.darkTextPrimary,
          fontSize: 14.sp,
        ),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
        behavior: SnackBarBehavior.floating,
      ),

      // Dialog
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.darkSurface,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.xlAll),
        titleTextStyle: TextStyle(
          fontSize: 20.sp,
          fontWeight: FontWeight.w600,
          color: AppColors.darkTextPrimary,
          fontFamily: fontFamily,
        ),
        contentTextStyle: TextStyle(
          fontSize: 14.sp,
          color: AppColors.darkTextSecondary,
          fontFamily: fontFamily,
        ),
      ),

      // Bottom sheet
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: AppColors.darkSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(AppRadius.xl),
            topRight: Radius.circular(AppRadius.xl),
          ),
        ),
        dragHandleColor: AppColors.darkTextTertiary,
        dragHandleSize: Size(40.w, 4.h),
      ),

      // Tab bar
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.primary,
        unselectedLabelColor: AppColors.darkTextTertiary,
        indicatorColor: AppColors.primary,
        labelStyle: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600),
        unselectedLabelStyle: TextStyle(
          fontSize: 14.sp,
          fontWeight: FontWeight.normal,
        ),
      ),

      // Chip
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.darkCard,
        selectedColor: AppColors.primary,
        labelStyle: TextStyle(
          fontSize: 12.sp,
          color: AppColors.darkTextPrimary,
        ),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.smAll),
        side: BorderSide.none,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // LIGHT THEME
  // ---------------------------------------------------------------------------

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.light(
      primary: AppColors.primary,
      primaryContainer: AppColors.primaryLight,
      secondary: AppColors.primary,
      secondaryContainer: AppColors.primaryLight,
      surface: AppColors.lightSurface,
      error: AppColors.error,
      onPrimary: Colors.black,
      onSecondary: Colors.black,
      onSurface: AppColors.lightTextPrimary,
      onError: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: fontFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.lightBackground,
      cardColor: AppColors.lightCard,
      dividerColor: AppColors.lightDivider,

      // Text theme
      textTheme: _buildTextTheme(
        AppColors.lightTextPrimary,
        AppColors.lightTextSecondary,
      ),

      // App bar
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        titleTextStyle: TextStyle(
          fontSize: 18.sp,
          fontWeight: FontWeight.w600,
          color: AppColors.lightTextPrimary,
          fontFamily: fontFamily,
        ),
        iconTheme: const IconThemeData(color: AppColors.lightTextPrimary),
      ),

      // Buttons
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: _primaryButtonStyle(colorScheme),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: _outlineButtonStyle(colorScheme),
      ),
      textButtonTheme: TextButtonThemeData(
        style: _textButtonStyle(colorScheme),
      ),

      // Input
      inputDecorationTheme: _inputDecorationTheme(false),

      // Card
      cardTheme: CardThemeData(
        color: AppColors.lightCard,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
        margin: EdgeInsets.zero,
      ),

      // Bottom navigation
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: AppColors.lightSurface,
        selectedItemColor: AppColors.primaryDark,
        unselectedItemColor: AppColors.lightTextTertiary,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedLabelStyle: TextStyle(
          fontSize: 12.sp,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: TextStyle(
          fontSize: 12.sp,
          fontWeight: FontWeight.normal,
        ),
      ),

      // FAB
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.black,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
      ),

      // Divider
      dividerTheme: const DividerThemeData(
        color: AppColors.lightDivider,
        thickness: 1,
        space: 1,
      ),

      // Checkbox
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.primary;
          }
          return Colors.transparent;
        }),
        checkColor: WidgetStateProperty.all(Colors.black),
        side: const BorderSide(color: AppColors.lightTextTertiary, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),

      // Switch
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.primary;
          }
          return AppColors.lightTextTertiary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.primary.withOpacity(0.3);
          }
          return AppColors.lightDivider;
        }),
      ),

      // Progress indicator
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: AppColors.lightDivider,
      ),

      // Snackbar
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.lightTextPrimary,
        contentTextStyle: TextStyle(
          color: AppColors.lightSurface,
          fontSize: 14.sp,
        ),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
        behavior: SnackBarBehavior.floating,
      ),

      // Dialog
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.lightSurface,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.xlAll),
        titleTextStyle: TextStyle(
          fontSize: 20.sp,
          fontWeight: FontWeight.w600,
          color: AppColors.lightTextPrimary,
          fontFamily: fontFamily,
        ),
        contentTextStyle: TextStyle(
          fontSize: 14.sp,
          color: AppColors.lightTextSecondary,
          fontFamily: fontFamily,
        ),
      ),

      // Bottom sheet
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: AppColors.lightSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(AppRadius.xl),
            topRight: Radius.circular(AppRadius.xl),
          ),
        ),
        dragHandleColor: AppColors.lightTextTertiary,
        dragHandleSize: Size(40.w, 4.h),
      ),

      // Tab bar
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.primaryDark,
        unselectedLabelColor: AppColors.lightTextTertiary,
        indicatorColor: AppColors.primary,
        labelStyle: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600),
        unselectedLabelStyle: TextStyle(
          fontSize: 14.sp,
          fontWeight: FontWeight.normal,
        ),
      ),

      // Chip
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.lightSurfaceVariant,
        selectedColor: AppColors.primary,
        labelStyle: TextStyle(
          fontSize: 12.sp,
          color: AppColors.lightTextPrimary,
        ),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.smAll),
        side: BorderSide.none,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // LEGACY COLORS (For gradual migration)
  // ---------------------------------------------------------------------------

  // These are deprecated - use AppColors instead
  @Deprecated('Use AppColors.primary instead')
  static const Color primaryColor = AppColors.darkSurface;
  @Deprecated('Use AppColors.darkSurfaceVariant instead')
  static const Color secondaryColor = AppColors.darkSurfaceVariant;
  @Deprecated('Use AppColors.primary instead')
  static const Color accentColor = AppColors.primary;
  @Deprecated('Use AppColors.darkSurface instead')
  static const Color surfaceColor = AppColors.darkSurface;
  @Deprecated('Use AppColors.darkBackground instead')
  static const Color backgroundColor = AppColors.darkBackground;
  @Deprecated('Use AppColors.darkCard instead')
  static const Color cardColor = AppColors.darkCard;
  @Deprecated('Use AppColors.darkTextPrimary instead')
  static const Color textPrimary = AppColors.darkTextPrimary;
  @Deprecated('Use AppColors.darkTextSecondary instead')
  static const Color textSecondary = AppColors.darkTextSecondary;
  @Deprecated('Use AppColors.darkTextTertiary instead')
  static const Color textTertiary = AppColors.darkTextTertiary;
  @Deprecated('Use AppColors.success instead')
  static const Color successColor = AppColors.success;
  @Deprecated('Use AppColors.error instead')
  static const Color errorColor = AppColors.error;
  @Deprecated('Use AppColors.warning instead')
  static const Color warningColor = AppColors.warning;
  @Deprecated('Use AppColors.info instead')
  static const Color infoColor = AppColors.info;

  // Legacy gradients
  @Deprecated('Use AppColors.primaryGradient instead')
  static const LinearGradient primaryGradient = AppColors.primaryGradient;
  @Deprecated('Use AppColors.primaryGradient instead')
  static const LinearGradient accentGradient = AppColors.primaryGradient;
  @Deprecated('Use AppColors.darkGradient instead')
  static const LinearGradient cardGradient = AppColors.darkGradient;

  // Legacy sizes
  @Deprecated('Use AppIconSize instead')
  static const double iconLarge = 48.0;
  @Deprecated('Use AppIconSize instead')
  static const double iconMedium = 24.0;
  @Deprecated('Use AppIconSize instead')
  static const double iconSmall = 20.0;
  @Deprecated('Use AppSpacing instead')
  static const double spacingSmall = 8.0;
  @Deprecated('Use AppSpacing instead')
  static const double spacingMedium = 16.0;
  @Deprecated('Use AppSpacing instead')
  static const double spacingLarge = 24.0;
  @Deprecated('Use AppSizes instead')
  static const double buttonHeight = 48.0;
  @Deprecated('Use AppSizes instead')
  static const double loaderSize = 20.0;

  // Legacy decorations
  @Deprecated('Use AppCard widget instead')
  static BoxDecoration get cardDecoration => BoxDecoration(
    color: AppColors.darkCard,
    borderRadius: AppRadius.lgAll,
    boxShadow: AppShadows.md(true),
  );

  @Deprecated('Use AppCard widget instead')
  static BoxDecoration get elevatedCardDecoration => BoxDecoration(
    gradient: AppColors.darkGradient,
    borderRadius: AppRadius.lgAll,
    boxShadow: AppShadows.lg(true),
  );

  // Legacy button styles
  @Deprecated('Use theme button styles instead')
  static ButtonStyle get primaryButtonStyle => ElevatedButton.styleFrom(
    backgroundColor: AppColors.primary,
    foregroundColor: Colors.black,
    padding: EdgeInsets.symmetric(
      horizontal: AppSpacing.lg,
      vertical: AppSpacing.md,
    ),
    shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
    elevation: 0,
    textStyle: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w600),
  );

  @Deprecated('Use theme button styles instead')
  static ButtonStyle get secondaryButtonStyle => ElevatedButton.styleFrom(
    backgroundColor: Colors.transparent,
    foregroundColor: AppColors.darkTextPrimary,
    padding: EdgeInsets.symmetric(
      horizontal: AppSpacing.lg,
      vertical: AppSpacing.md,
    ),
    shape: RoundedRectangleBorder(
      borderRadius: AppRadius.mdAll,
      side: BorderSide(color: AppColors.darkTextSecondary, width: 1),
    ),
    elevation: 0,
    textStyle: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w600),
  );

  @Deprecated('Use theme button styles instead')
  static ButtonStyle get outlineButtonStyle => OutlinedButton.styleFrom(
    foregroundColor: AppColors.primary,
    side: const BorderSide(color: AppColors.primary, width: 1.5),
    padding: EdgeInsets.symmetric(
      horizontal: AppSpacing.lg,
      vertical: AppSpacing.md,
    ),
    shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
    textStyle: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w600),
  );

  /// Legacy textTheme getter for compatibility with existing screens
  /// Use context.textTheme instead in new code
  @Deprecated('Use context.textTheme or Theme.of(context).textTheme instead')
  static TextTheme get textTheme =>
      _buildTextTheme(AppColors.darkTextPrimary, AppColors.darkTextSecondary);
  @Deprecated('Use InputDecorationTheme instead')
  static InputDecoration get inputDecoration => InputDecoration(
    filled: true,
    fillColor: AppColors.darkCard,
    border: OutlineInputBorder(
      borderRadius: AppRadius.mdAll,
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: AppRadius.mdAll,
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: AppRadius.mdAll,
      borderSide: const BorderSide(color: AppColors.primary, width: 2),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: AppRadius.mdAll,
      borderSide: const BorderSide(color: AppColors.error, width: 1),
    ),
    contentPadding: EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: AppSpacing.md,
    ),
    hintStyle: const TextStyle(color: AppColors.darkTextTertiary),
  );
}

// =============================================================================
// THEME EXTENSIONS
// =============================================================================

/// Extension to get theme colors easily
extension ThemeExtension on BuildContext {
  /// Get current theme data
  ThemeData get theme => Theme.of(this);

  /// Get current color scheme
  ColorScheme get colorScheme => Theme.of(this).colorScheme;

  /// Get current text theme
  TextTheme get textTheme => Theme.of(this).textTheme;

  /// Check if current theme is dark mode
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  /// Get background color based on current theme
  Color get backgroundColor =>
      isDark ? AppColors.darkBackground : AppColors.lightBackground;

  /// Get surface color based on current theme
  Color get surfaceColor =>
      isDark ? AppColors.darkSurface : AppColors.lightSurface;

  /// Get card color based on current theme
  Color get cardColor => isDark ? AppColors.darkCard : AppColors.lightCard;

  /// Get primary text color based on current theme
  Color get textPrimary =>
      isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;

  /// Get secondary text color based on current theme
  Color get textSecondary =>
      isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

  /// Get tertiary text color based on current theme
  Color get textTertiary =>
      isDark ? AppColors.darkTextTertiary : AppColors.lightTextTertiary;

  /// Get divider color based on current theme
  Color get dividerColor =>
      isDark ? AppColors.darkDivider : AppColors.lightDivider;
}

// =============================================================================
// LEGACY CUSTOM WIDGETS (For gradual migration)
// =============================================================================

/// Legacy GradientCard - Use AppCard instead
@Deprecated('Use AppCard widget instead')
class GradientCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;

  const GradientCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: margin,
        padding: padding,
        decoration: AppTheme.elevatedCardDecoration,
        child: child,
      ),
    );
  }
}

/// Legacy PrimaryButton - Use ElevatedButton with theme instead
@Deprecated('Use AppButton or ElevatedButton instead')
class PrimaryButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;

  const PrimaryButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: AppSizes.buttonHeightMd,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        child:
            isLoading
                ? SizedBox(
                  height: AppSizes.loaderMd,
                  width: AppSizes.loaderMd,
                  child: const CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
                  ),
                )
                : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: AppIconSize.sm),
                      SizedBox(width: AppSpacing.sm),
                    ],
                    Text(text),
                  ],
                ),
      ),
    );
  }
}

/// Legacy SecondaryButton - Use OutlinedButton with theme instead
@Deprecated('Use AppButton or OutlinedButton instead')
class SecondaryButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final IconData? icon;

  const SecondaryButton({
    super.key,
    required this.text,
    this.onPressed,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: AppSizes.buttonHeightMd,
      child: OutlinedButton(
        onPressed: onPressed,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: AppIconSize.sm),
              SizedBox(width: AppSpacing.sm),
            ],
            Text(text),
          ],
        ),
      ),
    );
  }
}

/// Legacy CustomTextField - Use AppTextField instead
@Deprecated('Use AppTextField widget instead')
class CustomTextField extends StatelessWidget {
  final String? label;
  final String? hint;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final bool obscureText;
  final Widget? suffixIcon;
  final Widget? prefixIcon;
  final String? Function(String?)? validator;
  final int? maxLines;
  final bool enabled;
  final void Function(String)? onChanged;
  final FocusNode? focusNode;
  final TextInputAction? textInputAction;
  final void Function(String)? onFieldSubmitted;

  const CustomTextField({
    super.key,
    this.label,
    this.hint,
    this.controller,
    this.keyboardType,
    this.obscureText = false,
    this.suffixIcon,
    this.prefixIcon,
    this.validator,
    this.maxLines = 1,
    this.enabled = true,
    this.onChanged,
    this.focusNode,
    this.textInputAction,
    this.onFieldSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: context.textTheme.titleSmall?.copyWith(
              color: context.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: AppSpacing.sm),
        ],
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          maxLines: maxLines,
          enabled: enabled,
          focusNode: focusNode,
          textInputAction: textInputAction,
          onFieldSubmitted: onFieldSubmitted,
          onChanged: onChanged,
          style: context.textTheme.bodyLarge?.copyWith(
            color: context.textPrimary,
          ),
          decoration: InputDecoration(
            hintText: hint,
            suffixIcon: suffixIcon,
            prefixIcon: prefixIcon,
          ),
          validator: validator,
        ),
      ],
    );
  }
}
