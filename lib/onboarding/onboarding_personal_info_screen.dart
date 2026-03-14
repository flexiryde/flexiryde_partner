// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../theme/app_theme.dart';
import '../theme/app_widgets.dart';
import 'onboarding_controller.dart';
import 'onboarding_company_info_screen.dart';
import 'onboarding_verification_screen.dart';

/// Step 2: Personal Information Screen
class OnboardingPersonalInfoScreen extends StatefulWidget {
  final OnboardingController controller;

  const OnboardingPersonalInfoScreen({super.key, required this.controller});

  @override
  State<OnboardingPersonalInfoScreen> createState() =>
      _OnboardingPersonalInfoScreenState();
}

class _OnboardingPersonalInfoScreenState
    extends State<OnboardingPersonalInfoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _cityController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  String? _selectedCountry;
  String? _selectedState;
  List<String> _states = [];

  // Available countries and states
  final Map<String, List<String>> _countriesAndStates = {
    'Nigeria': ['Lagos', 'Abuja', 'Port Harcourt'],
  };

  @override
  void initState() {
    super.initState();
    // Load existing data if available
    final data = widget.controller.data;
    _firstNameController.text = data.firstName ?? '';
    _lastNameController.text = data.lastName ?? '';
    _emailController.text = data.email ?? '';
    _phoneController.text = data.phone ?? '';
    _cityController.text = data.city ?? '';
    _selectedCountry = data.country;
    _selectedState = data.state;
    if (_selectedCountry != null) {
      _states = _countriesAndStates[_selectedCountry] ?? [];
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  void _onCountryChanged(String? country) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedCountry = country;
      _selectedState = null;
      _states = country != null ? _countriesAndStates[country] ?? [] : [];
    });
  }

  void _onStateChanged(String? state) {
    HapticFeedback.selectionClick();
    setState(() => _selectedState = state);
  }

  void _continue() {
    if (!_formKey.currentState!.validate()) return;

    // Update controller with form data
    widget.controller.updatePersonalInfo(
      firstName: _firstNameController.text.trim(),
      lastName: _lastNameController.text.trim(),
      email: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
      password: _passwordController.text,
      country: _selectedCountry,
      state: _selectedState,
      city: _cityController.text.trim(),
    );

    HapticFeedback.mediumImpact();

    // Navigate to next step
    final nextScreen =
        widget.controller.data.accountType == 'company'
            ? OnboardingCompanyInfoScreen(controller: widget.controller)
            : OnboardingVerificationScreen(controller: widget.controller);

    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => nextScreen,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(1.0, 0.0),
              end: Offset.zero,
            ).animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
            ),
            child: child,
          );
        },
        transitionDuration: AppDurations.pageTransition,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;

    SystemChrome.setSystemUIOverlayStyle(
      isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
    );

    return Scaffold(
      backgroundColor: context.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_rounded,
            color: context.textPrimary,
            size: AppIconSize.sm,
          ),
          onPressed: () {
            HapticFeedback.lightImpact();
            Navigator.pop(context);
          },
        ),
        title: Text(
          'Personal Information',
          style: context.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Progress indicator
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: List.generate(5, (index) {
                  final step = index + 1;
                  final isActive = step == 2;
                  final isCompleted = step < 2;
                  return Expanded(
                    child: Container(
                      height: 3,
                      margin: EdgeInsets.only(
                        right: index < 4 ? AppSpacing.xs : 0,
                      ),
                      decoration: BoxDecoration(
                        color:
                            isActive || isCompleted
                                ? AppColors.primary
                                : context.dividerColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  );
                }),
              ),
            ),

            // Form content
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Name fields
                      Row(
                        children: [
                          Expanded(
                            child: AppTextField(
                              label: 'First Name',
                              hint: 'John',
                              controller: _firstNameController,
                              textInputAction: TextInputAction.next,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Required';
                                }
                                return null;
                              },
                            ),
                          ),
                          SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: AppTextField(
                              label: 'Last Name',
                              hint: 'Doe',
                              controller: _lastNameController,
                              textInputAction: TextInputAction.next,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Required';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: AppSpacing.lg),

                      // Email
                      AppTextField(
                        label: 'Email Address',
                        hint: 'john@example.com',
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter your email';
                          }
                          if (!value.contains('@') || !value.contains('.')) {
                            return 'Please enter a valid email';
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: AppSpacing.lg),

                      // Phone
                      AppTextField(
                        label: 'Phone Number',
                        hint: '0700 100 1000',
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter your phone number';
                          }
                          if (value.length < 10) {
                            return 'Please enter a valid phone number';
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: AppSpacing.lg),

                      // Country dropdown
                      _buildDropdown(
                        label: 'Country',
                        hint: 'Select your country',
                        value: _selectedCountry,
                        items: _countriesAndStates.keys.toList(),
                        onChanged: _onCountryChanged,
                      ),
                      SizedBox(height: AppSpacing.lg),

                      // State and City row
                      Row(
                        children: [
                          Expanded(
                            child: _buildDropdown(
                              label: 'State',
                              hint: 'Select',
                              value: _selectedState,
                              items: _states,
                              onChanged: _onStateChanged,
                              enabled: _selectedCountry != null,
                            ),
                          ),
                          SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: AppTextField(
                              label: 'City',
                              hint: 'Your city',
                              controller: _cityController,
                              textInputAction: TextInputAction.next,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Required';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: AppSpacing.lg),

                      // Password
                      AppTextField(
                        label: 'Password',
                        hint: 'Create a strong password',
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.next,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: context.textTertiary,
                            size: AppIconSize.sm,
                          ),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            setState(
                              () => _obscurePassword = !_obscurePassword,
                            );
                          },
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter a password';
                          }
                          if (value.length < 6) {
                            return 'Password must be at least 6 characters';
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: AppSpacing.lg),

                      // Confirm Password
                      AppTextField(
                        label: 'Confirm Password',
                        hint: 'Confirm your password',
                        controller: _confirmPasswordController,
                        obscureText: _obscureConfirmPassword,
                        textInputAction: TextInputAction.done,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureConfirmPassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: context.textTertiary,
                            size: AppIconSize.sm,
                          ),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            setState(
                              () =>
                                  _obscureConfirmPassword =
                                      !_obscureConfirmPassword,
                            );
                          },
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please confirm your password';
                          }
                          if (value != _passwordController.text) {
                            return 'Passwords do not match';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Continue Button
            Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: AppButton.primary(
                text: 'Continue',
                onPressed: _continue,
                icon: Icons.arrow_forward_rounded,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDropdown({
    required String label,
    required String hint,
    required String? value,
    required List<String> items,
    required void Function(String?) onChanged,
    bool enabled = true,
  }) {
    final isDark = context.isDark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.textTheme.titleSmall?.copyWith(
            color: context.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: AppSpacing.sm),
        Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkCard : AppColors.lightCard,
            borderRadius: AppRadius.mdAll,
            border: Border.all(color: context.dividerColor, width: 1),
          ),
          child: DropdownButtonFormField<String>(
            value: value,
            isExpanded: true,
            decoration: InputDecoration(
              contentPadding: EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.smd,
              ),
              border: InputBorder.none,
              hintText: hint,
              hintStyle: TextStyle(
                color: context.textTertiary,
                fontSize: 14.sp,
              ),
            ),
            dropdownColor: isDark ? AppColors.darkCard : AppColors.lightCard,
            style: context.textTheme.bodyLarge?.copyWith(
              color: context.textPrimary,
            ),
            icon: Icon(
              Icons.keyboard_arrow_down_rounded,
              color: enabled ? context.textSecondary : context.textTertiary,
            ),
            items:
                items
                    .map(
                      (item) =>
                          DropdownMenuItem(value: item, child: Text(item)),
                    )
                    .toList(),
            onChanged: enabled ? onChanged : null,
          ),
        ),
      ],
    );
  }
}
