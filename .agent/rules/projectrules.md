---
trigger: always_on
---

# FlexiRyde Partner - Project Rules & Design System

> Premium Uber-inspired design system with light/dark mode support and responsive layouts.

## Design Philosophy

**Clean • Minimal • Premium • Responsive**

- Generous whitespace and clear visual hierarchy
- Bold typography with purposeful weight variations
- Subtle shadows, glassmorphism, and micro-animations
- Dark mode as primary experience, light mode as equal citizen
- Responsive layouts for all device sizes

---

## Color System

### Usage Rules

```dart
// ✅ CORRECT - Use context extensions
final bgColor = context.backgroundColor;
final textColor = context.textPrimary;
final cardBg = context.cardColor;

// ✅ CORRECT - Use AppColors for semantic colors
backgroundColor: AppColors.success;
backgroundColor: AppColors.error;

// ❌ WRONG - Never hardcode colors
backgroundColor: Color(0xFF121212);
backgroundColor: Colors.white;
```

### Color Tokens

| Token | Dark Mode | Light Mode | Usage |
|-------|-----------|------------|-------|
| `backgroundColor` | #000000 | #F8F9FA | Scaffold backgrounds |
| `surfaceColor` | #121212 | #FFFFFF | Elevated surfaces |
| `cardColor` | #1A1A1A | #FFFFFF | Card backgrounds |
| `textPrimary` | #FFFFFF | #1A1A1A | Primary text |
| `textSecondary` | #B3B3B3 | #6B7280 | Secondary text |
| `textTertiary` | #757575 | #9CA3AF | Hints, placeholders |
| `dividerColor` | #2C2C2C | #E8E8E8 | Dividers, borders |
| `primary` | #FFD700 | #FFD700 | Brand accent (golden) |

---

## Typography

### Font Family
Use **Inter** as the primary font family.

### Text Styles

| Style | Size | Weight | Usage |
|-------|------|--------|-------|
| `displayLarge` | 32.sp | Bold | Hero headings |
| `displayMedium` | 28.sp | Bold | Page titles |
| `displaySmall` | 24.sp | SemiBold | Section headers |
| `headlineLarge` | 22.sp | SemiBold | Large headings |
| `headlineMedium` | 20.sp | SemiBold | Medium headings |
| `headlineSmall` | 18.sp | SemiBold | Small headings |
| `titleLarge` | 16.sp | SemiBold | Card titles |
| `titleMedium` | 14.sp | Medium | Subtitles |
| `titleSmall` | 12.sp | Medium | Labels |
| `bodyLarge` | 16.sp | Regular | Body text |
| `bodyMedium` | 14.sp | Regular | Default body |
| `bodySmall` | 12.sp | Regular | Captions |
| `labelLarge` | 14.sp | Medium | Button text |
| `labelMedium` | 12.sp | Medium | Small labels |
| `labelSmall` | 10.sp | Medium | Tiny labels |

### Usage

```dart
// ✅ CORRECT - Use theme text styles
Text('Title', style: context.textTheme.headlineMedium);
Text('Body', style: context.textTheme.bodyMedium?.copyWith(
  color: context.textSecondary,
));

// ❌ WRONG - Never hardcode font sizes
Text('Title', style: TextStyle(fontSize: 20));
```

---

## Spacing System

Use the 4px grid system via `AppSpacing`:

| Token | Value | Usage |
|-------|-------|-------|
| `xxs` | 2.w | Micro spacing |
| `xs` | 4.w | Inline spacing |
| `sm` | 8.w | Compact spacing |
| `smd` | 12.w | Small sections |
| `md` | 16.w | Default spacing |
| `mlg` | 20.w | Medium-large |
| `lg` | 24.w | Section spacing |
| `xl` | 32.w | Large sections |
| `xxl` | 40.w | Page margins |
| `xxxl` | 48.w | Hero sections |

```dart
// ✅ CORRECT
SizedBox(height: AppSpacing.md);
Padding(padding: EdgeInsets.all(AppSpacing.lg));

// ❌ WRONG
SizedBox(height: 16);
Padding(padding: EdgeInsets.all(24));
```

---

## Icon Sizes

Use `AppIconSize`:

| Token | Value | Usage |
|-------|-------|-------|
| `xs` | 16.w | Small inline icons |
| `sm` | 20.w | Default inline |
| `md` | 24.w | Standard icons |
| `lg` | 32.w | Emphasis icons |
| `xl` | 48.w | Featured icons |
| `xxl` | 64.w | Hero icons |

---

## Border Radius

Use `AppRadius`:

| Token | Value | Usage |
|-------|-------|-------|
| `xs` | 4.r | Small elements |
| `sm` | 8.r | Buttons, inputs |
| `md` | 12.r | Cards, containers |
| `lg` | 16.r | Large cards |
| `xl` | 24.r | Modal sheets |
| `full` | 999.r | Pills, circles |

```dart
// ✅ CORRECT
borderRadius: AppRadius.mdAll;  // BorderRadius.circular(12.r)
borderRadius: BorderRadius.circular(AppRadius.lg);

// ❌ WRONG
borderRadius: BorderRadius.circular(12);
```

---

## Component Guidelines

### Buttons

Use `AppButton` widget:

```dart
// Primary action
AppButton.primary(
  text: 'Continue',
  onPressed: () {},
  icon: Icons.arrow_forward,
);

// Secondary action
AppButton.secondary(text: 'Cancel', onPressed: () {});

// Outline style
AppButton.outline(text: 'Learn More', onPressed: () {});

// Text button
AppButton.text(text: 'Skip', onPressed: () {});
```

### Text Fields

Use `AppTextField` widget:

```dart
AppTextField(
  label: 'Email Address',
  hint: 'Enter your email',
  controller: _emailController,
  keyboardType: TextInputType.emailAddress,
  validator: (value) => /* validation */,
);
```

### Cards

Use `AppCard` widget:

```dart
// Flat card
AppCard.flat(child: content);

// Elevated card with shadow
AppCard.elevated(child: content);

// Glassmorphic card
AppCard.glass(child: content);
```

### Loading States

Use skeleton loaders for premium feel:

```dart
// Text skeleton
AppSkeleton.text(width: 150.w);

// Avatar skeleton
AppSkeleton.avatar(size: 48.w);

// Card skeleton
AppSkeleton.card(height: 120.h);
```

---

## Responsive Design

### Breakpoints

| Device | Width | Token |
|--------|-------|-------|
| Mobile | < 600 | `isMobile` |
| Tablet | 600 - 900 | `isTablet` |
| Desktop | > 900 | `isDesktop` |

### Usage

```dart
// Check device type
if (AppResponsive.isMobile(context)) { /* mobile layout */ }
if (AppResponsive.isTablet(context)) { /* tablet layout */ }
if (AppResponsive.isDesktop(context)) { /* desktop layout */ }

// Adaptive padding
padding: AppResponsive.screenPadding(context);

// Adaptive grid columns
gridColumns: AppResponsive.gridColumns(context);

// Adaptive form width
constraints: BoxConstraints(maxWidth: AppResponsive.formMaxWidth(context));
```

### Layout Rules

1. **Mobile First**: Design for mobile, enhance for larger screens
2. **Max Width Forms**: Limit form width on tablets/desktop (500-600.w)
3. **Grid Layouts**: Use ResponsiveGridView with adaptive columns
4. **Horizontal Padding**: Mobile 16.w, Tablet 32.w, Desktop 40.w

---

## Animation Guidelines

### Durations

Use `AppDurations`:

| Token | Value | Usage |
|-------|-------|-------|
| `fastest` | 100ms | Micro-interactions |
| `fast` | 150ms | Quick feedback |
| `normal` | 200ms | Standard transitions |
| `medium` | 300ms | State changes |
| `slow` | 400ms | Emphasis |
| `pageTransition` | 600ms | Page navigation |

### Curves

Use `AppCurves`:

| Token | Usage |
|-------|-------|
| `standard` | Most animations |
| `enter` | Elements entering |
| `exit` | Elements leaving |
| `bounce` | Playful emphasis |
| `spring` | Elastic feedback |

### Haptic Feedback

Always include haptic feedback on interactions:

```dart
onTap: () {
  HapticFeedback.lightImpact();  // Light tap
  // or
  HapticFeedback.mediumImpact(); // Button press
  // or
  HapticFeedback.heavyImpact();  // Important action
}
```

---

## Screen Structure Template

```dart
class ExampleScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    
    return Scaffold(
      backgroundColor: context.backgroundColor,
      appBar: AppBar(
        title: Text('Screen Title'),
      ),
      body: SafeArea(
        child: AppRefreshIndicator(
          onRefresh: () async { /* refresh logic */ },
          child: SingleChildScrollView(
            padding: AppResponsive.screenPadding(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Content using AppSpacing, AppCard, etc.
              ],
            ),
          ),
        ),
      ),
    );
  }
}
```

---

## File Structure

```
lib/
├── main.dart              # App entry point
├── theme/
│   ├── app_theme.dart     # Colors, typography, theme data
│   ├── app_widgets.dart   # Custom widget library
│   └── theme_provider.dart # Theme state management
├── widgets/               # Shared reusable widgets
├── screens/               # Screen implementations
├── services/              # Business logic, API calls
└── models/                # Data models
```

---

## Import Conventions

```dart
// Theme imports
import 'package:flexiryde_partner/theme/app_theme.dart';
import 'package:flexiryde_partner/theme/app_widgets.dart';
import 'package:flexiryde_partner/theme/theme_provider.dart';

// Always import flutter_screenutil for responsive sizing
import 'package:flutter_screenutil/flutter_screenutil.dart';
```

---

## Checklist for New Screens

- [ ] Uses `context.backgroundColor` for scaffold
- [ ] Uses `context.textTheme` for all text styles
- [ ] Uses `AppSpacing` for all spacing values
- [ ] Uses `AppRadius` for all border radii
- [ ] Uses `AppIconSize` for all icon sizes
- [ ] Implements responsive layout with `AppResponsive`
- [ ] Includes haptic feedback on interactions
- [ ] Has loading states with `AppSkeleton`
- [ ] Has error states with `AppErrorState`
- [ ] Works in both light and dark modes
- [ ] Touch targets are minimum 44x44 points
