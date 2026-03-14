import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

/// Theme provider for managing app theme state
///
/// Supports:
/// - System theme following (default)
/// - Manual light/dark mode switching
/// - Theme persistence
/// - System UI overlay style management
class ThemeProvider extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.dark;

  /// Current theme mode
  ThemeMode get themeMode => _themeMode;

  /// Check if current effective theme is dark
  bool get isDarkMode {
    if (_themeMode == ThemeMode.system) {
      // Get system brightness
      final brightness =
          SchedulerBinding.instance.platformDispatcher.platformBrightness;
      return brightness == Brightness.dark;
    }
    return _themeMode == ThemeMode.dark;
  }

  /// Check if following system theme
  bool get isSystemMode => _themeMode == ThemeMode.system;

  /// Initialize theme provider
  ThemeProvider() {
    _loadSavedTheme();
  }

  /// Set theme mode
  void setThemeMode(ThemeMode mode) {
    if (_themeMode != mode) {
      _themeMode = mode;
      _updateSystemUIStyle();
      _saveTheme(mode);
      notifyListeners();
    }
  }

  /// Toggle between light and dark mode
  /// Disabled: Enforcing Dark Mode
  void toggleTheme() {
    // Enforcing Dark Mode - disable toggle
    if (_themeMode != ThemeMode.dark) {
      setDarkMode();
    }
  }

  /// Set to light mode
  /// Disabled: Enforcing Dark Mode
  void setLightMode() {
    // Enforcing Dark Mode - do nothing or set to dark
    setDarkMode();
  }

  /// Set to dark mode
  void setDarkMode() => setThemeMode(ThemeMode.dark);

  /// Set to follow system theme
  /// Disabled: Enforcing Dark Mode
  void setSystemMode() => setThemeMode(ThemeMode.dark);

  /// Update system UI overlay style based on current theme
  void _updateSystemUIStyle() {
    final isDark = isDarkMode;

    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor:
            isDark ? const Color(0xFF000000) : const Color(0xFFF8F9FA),
        systemNavigationBarIconBrightness:
            isDark ? Brightness.light : Brightness.dark,
      ),
    );
  }

  /// Load saved theme from storage
  /// Using simple in-memory storage for now
  /// TODO: Replace with SharedPreferences or secure storage
  Future<void> _loadSavedTheme() async {
    // Default to dark mode
    _themeMode = ThemeMode.dark;
    _updateSystemUIStyle();
  }

  /// Save theme to storage
  Future<void> _saveTheme(ThemeMode mode) async {
    // TODO: Implement persistence with SharedPreferences
    // final prefs = await SharedPreferences.getInstance();
    // await prefs.setInt('theme_mode', mode.index);
  }

  /// Called when system theme changes (for system mode)
  void onSystemThemeChanged() {
    if (_themeMode == ThemeMode.system) {
      _updateSystemUIStyle();
      notifyListeners();
    }
  }
}

/// Theme mode selector widget
class ThemeModeSelector extends StatelessWidget {
  final ThemeProvider themeProvider;
  final bool showLabels;

  const ThemeModeSelector({
    super.key,
    required this.themeProvider,
    this.showLabels = true,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeProvider,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildModeButton(
              context,
              ThemeMode.system,
              Icons.settings_suggest_outlined,
              'System',
            ),
            const SizedBox(width: 8),
            _buildModeButton(
              context,
              ThemeMode.light,
              Icons.light_mode_outlined,
              'Light',
            ),
            const SizedBox(width: 8),
            _buildModeButton(
              context,
              ThemeMode.dark,
              Icons.dark_mode_outlined,
              'Dark',
            ),
          ],
        );
      },
    );
  }

  Widget _buildModeButton(
    BuildContext context,
    ThemeMode mode,
    IconData icon,
    String label,
  ) {
    final isSelected = themeProvider.themeMode == mode;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return GestureDetector(
      onTap: () => themeProvider.setThemeMode(mode),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? colorScheme.primary : theme.cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? colorScheme.primary : theme.dividerColor,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color:
                  isSelected
                      ? colorScheme.onPrimary
                      : theme.textTheme.bodyMedium?.color,
            ),
            if (showLabels) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color:
                      isSelected
                          ? colorScheme.onPrimary
                          : theme.textTheme.bodyMedium?.color,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Simple theme toggle button
class ThemeToggleButton extends StatelessWidget {
  final ThemeProvider themeProvider;
  final double iconSize;

  const ThemeToggleButton({
    super.key,
    required this.themeProvider,
    this.iconSize = 24,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeProvider,
      builder: (context, _) {
        final isDark = themeProvider.isDarkMode;

        return IconButton(
          onPressed: themeProvider.toggleTheme,
          icon: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, animation) {
              return RotationTransition(
                turns: animation,
                child: ScaleTransition(scale: animation, child: child),
              );
            },
            child: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              key: ValueKey(isDark),
              size: iconSize,
            ),
          ),
          tooltip: isDark ? 'Switch to light mode' : 'Switch to dark mode',
        );
      },
    );
  }
}
