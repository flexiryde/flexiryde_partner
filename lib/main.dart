import 'splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'theme/app_theme.dart';
import 'theme/theme_provider.dart';
import 'package:overlay_support/overlay_support.dart';
import 'partner_notification_service.dart';
import 'admin_migration_screen.dart';
import 'services/migration_script.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase only if not already initialized
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    // Firebase already initialized - this can happen on hot restart
    debugPrint('Firebase already initialized: $e');
  }

  // Note: flutter_paystack_max doesn't require explicit initialization
  // The PaymentService is used directly in the promotion service

  runApp(
    ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: OverlaySupport.global(child: const MyApp()),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    PartnerNotificationService().start(context);

    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        // Initialize ScreenUtil for responsive scaling
        return ScreenUtilInit(
          designSize: const Size(
            375,
            812,
          ), // iPhone X size as base design reference
          minTextAdapt: true,
          splitScreenMode: true,
          builder: (context, child) {
            // Build themes INSIDE the ScreenUtilInit builder
            // after ScreenUtil is initialized
            return MaterialApp(
              title: 'FlexiRyde - Partner App',

              // Theme configuration - follows system by default
              themeMode: ThemeMode.dark,
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,

              debugShowCheckedModeBanner: false,
              scaffoldMessengerKey: scaffoldMessengerKey,
              home: const SplashScreen(),
              routes: {'/migration': (context) => const AdminMigrationScreen()},
            );
          },
        );
      },
    );
  }
}

// Migration Helper Widget - Add this to any screen for easy migration access
class MigrationHelper extends StatelessWidget {
  const MigrationHelper({super.key});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      onPressed: () async {
        // Show migration status first
        try {
          final status = await MigrationScript.checkMigrationStatus();

          if (status['migrationNeeded']) {
            // Show confirmation dialog
            final confirmed = await showDialog<bool>(
              context: context,
              builder:
                  (context) => AlertDialog(
                    title: const Text('Run Migration?'),
                    content: Text(
                      'Found ${status['customerFormat']} customer format and ${status['partnerFormat']} partner format bookings that need migration. Proceed?',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancel'),
                      ),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Run Migration'),
                      ),
                    ],
                  ),
            );

            if (confirmed == true) {
              // Navigate to migration screen
              Navigator.pushNamed(context, '/migration');
            }
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'No migration needed - all bookings are already in unified format!',
                ),
                backgroundColor: Colors.green,
              ),
            );
          }
        } catch (e) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error checking migration status: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      },
      label: const Text('Migration'),
      icon: const Icon(Icons.upgrade),
      backgroundColor: Colors.orange,
    );
  }
}

// =============================================================================
// USAGE NOTES
// =============================================================================
//
// RESPONSIVE DESIGN:
// Use .w, .h, .sp, .r from flutter_screenutil for all sizes, paddings, and 
// font sizes for pixel-perfect scaling.
// Example: SizedBox(height: 16.h), Text('Hello', style: TextStyle(fontSize: 18.sp))
//
// THEME ACCESS:
// Use context extensions from app_theme.dart:
// - context.isDark - Check if dark mode
// - context.textPrimary - Get primary text color
// - context.textSecondary - Get secondary text color
// - context.cardColor - Get card background color
// - context.backgroundColor - Get scaffold background color
//
// SPACING:
// Use AppSpacing class:
// - AppSpacing.xs (4.w), AppSpacing.sm (8.w), AppSpacing.md (16.w), etc.
//
// ICONS:
// Use AppIconSize class:
// - AppIconSize.sm (20.w), AppIconSize.md (24.w), AppIconSize.lg (32.w), etc.
//
// WIDGETS:
// Import 'theme/app_widgets.dart' for:
// - AppButton, AppTextField, AppCard, AppSkeleton, AppRefreshIndicator, etc.
//
// THEME SWITCHING:
// Access ThemeProvider via context.read<ThemeProvider>() or 
// context.watch<ThemeProvider>() for:
// - themeProvider.toggleTheme()
// - themeProvider.setLightMode()
// - themeProvider.setDarkMode()
// - themeProvider.setSystemMode()
