import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'theme/app_theme.dart';
import 'theme/app_widgets.dart';

// --- Partner Your Profile Screen Widget ---
class PartnerYourProfileScreen extends StatefulWidget {
  const PartnerYourProfileScreen({super.key});

  @override
  State<PartnerYourProfileScreen> createState() =>
      _PartnerYourProfileScreenState();
}

class _PartnerYourProfileScreenState extends State<PartnerYourProfileScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();

  // Personal info controllers
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _cityController = TextEditingController();

  // Company info controllers
  final _companyNameController = TextEditingController();
  final _registrationNumberController = TextEditingController();
  final _taxIdController = TextEditingController();
  final _companyAddressController = TextEditingController();
  final _companyPhoneController = TextEditingController();
  final _companyEmailController = TextEditingController();

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  String _accountType = 'individual'; // 'individual' or 'company'
  String? _selectedCountry;
  String? _selectedState;
  List<String> _states = [];

  bool _isLoading = false;
  XFile? _pickedImage;
  String? _networkImageUrl;

  // Match onboarding exactly
  final Map<String, List<String>> _countriesAndStates = {
    'Nigeria': ['Lagos', 'Abuja', 'Port Harcourt'],
  };

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic),
    );

    _animationController.forward();
    _loadPartnerData();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    _companyNameController.dispose();
    _registrationNumberController.dispose();
    _taxIdController.dispose();
    _companyAddressController.dispose();
    _companyPhoneController.dispose();
    _companyEmailController.dispose();
    super.dispose();
  }

  Future<void> _loadPartnerData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final doc =
        await FirebaseFirestore.instance
            .collection('partners')
            .doc(user.uid)
            .get();
    if (doc.exists && doc.data() != null) {
      final data = doc.data()!;
      _firstNameController.text = data['firstName'] ?? '';
      _lastNameController.text = data['lastName'] ?? '';
      _emailController.text = data['email'] ?? user.email ?? '';
      _phoneController.text = data['phone'] ?? '';
      _cityController.text = data['city'] ?? '';

      // Company fields
      _companyNameController.text = data['companyName'] ?? '';
      _registrationNumberController.text =
          data['registrationNumber'] ?? data['companyRegNumber'] ?? '';
      _taxIdController.text = data['taxId'] ?? '';
      _companyAddressController.text = data['companyAddress'] ?? '';
      _companyPhoneController.text = data['companyPhone'] ?? '';
      _companyEmailController.text = data['companyEmail'] ?? '';

      setState(() {
        _accountType = data['accountType'] ?? 'individual';

        final country = data['country'] as String?;
        final state = data['state'] as String?;
        _selectedCountry =
            _countriesAndStates.containsKey(country) ? country : null;
        if (_selectedCountry != null) {
          _states = _countriesAndStates[_selectedCountry] ?? [];
          _selectedState = _states.contains(state) ? state : null;
        }

        _networkImageUrl = data['avatarUrl'];
      });
    }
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

  Future<void> _pickImage() async {
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
    );
    if (image != null) {
      setState(() {
        _pickedImage = image;
      });
    }
  }

  Future<void> _updateProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("User not logged in");

      String? newAvatarUrl = _networkImageUrl;

      if (_pickedImage != null) {
        final fileExtension = p.extension(_pickedImage!.path);
        final storagePath = 'partner_avatars/${user.uid}$fileExtension';
        final ref = FirebaseStorage.instance.ref(storagePath);
        await ref.putFile(File(_pickedImage!.path));
        newAvatarUrl = await ref.getDownloadURL();
      }

      final updatedData = <String, dynamic>{
        'firstName': _firstNameController.text.trim(),
        'lastName': _lastNameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'country': _selectedCountry,
        'state': _selectedState,
        'city': _cityController.text.trim(),
        'avatarUrl': newAvatarUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // Add company fields only for company accounts
      if (_accountType == 'company') {
        updatedData.addAll({
          'companyName': _companyNameController.text.trim(),
          'registrationNumber': _registrationNumberController.text.trim(),
          'taxId': _taxIdController.text.trim(),
          'companyAddress': _companyAddressController.text.trim(),
          'companyPhone': _companyPhoneController.text.trim(),
          'companyEmail': _companyEmailController.text.trim(),
        });
      }

      await FirebaseFirestore.instance
          .collection('partners')
          .doc(user.uid)
          .set(updatedData, SetOptions(merge: true));
      await user.updateDisplayName(
        '${_firstNameController.text.trim()} ${_lastNameController.text.trim()}',
      );
      if (newAvatarUrl != null) {
        await user.updatePhotoURL(newAvatarUrl);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Profile updated successfully!'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update profile: $e'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
          'Your Profile',
          style: context.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: SlideTransition(
        position: _slideAnimation,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              120.h,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Profile picture
                  _buildProfilePictureUploader(),
                  SizedBox(height: AppSpacing.xl),

                  // Account type badge (read-only)
                  _buildAccountTypeBadge(),
                  SizedBox(height: AppSpacing.xl),

                  // --- Personal Information ---
                  _buildSectionTitle('Personal Information'),
                  SizedBox(height: AppSpacing.md),

                  // First Name + Last Name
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

                  // Email (non-editable)
                  AppTextField(
                    label: 'Email Address',
                    hint: 'john@example.com',
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    enabled: false,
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
                  SizedBox(height: AppSpacing.xl),

                  // --- Location ---
                  _buildSectionTitle('Location'),
                  SizedBox(height: AppSpacing.md),

                  // Country dropdown
                  _buildDropdown(
                    label: 'Country',
                    hint: 'Select your country',
                    value: _selectedCountry,
                    items: _countriesAndStates.keys.toList(),
                    onChanged: _onCountryChanged,
                  ),
                  SizedBox(height: AppSpacing.lg),

                  // State + City row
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

                  // --- Company Information (company accounts only) ---
                  if (_accountType == 'company') ...[
                    SizedBox(height: AppSpacing.xl),
                    _buildSectionTitle('Company Information'),
                    SizedBox(height: AppSpacing.md),

                    AppTextField(
                      label: 'Company Name',
                      hint: 'Enter company name',
                      controller: _companyNameController,
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Required';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: AppSpacing.lg),

                    AppTextField(
                      label: 'Registration Number',
                      hint: 'Enter registration number',
                      controller: _registrationNumberController,
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Required';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: AppSpacing.lg),

                    AppTextField(
                      label: 'Tax ID / VAT Number',
                      hint: 'Enter tax identification number',
                      controller: _taxIdController,
                      textInputAction: TextInputAction.next,
                    ),
                    SizedBox(height: AppSpacing.lg),

                    AppTextField(
                      label: 'Company Address',
                      hint: 'Enter full company address',
                      controller: _companyAddressController,
                      textInputAction: TextInputAction.next,
                      maxLines: 2,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Required';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: AppSpacing.lg),

                    AppTextField(
                      label: 'Company Phone',
                      hint: '+234 800 000 0000',
                      controller: _companyPhoneController,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                    ),
                    SizedBox(height: AppSpacing.lg),

                    AppTextField(
                      label: 'Company Email',
                      hint: 'company@example.com',
                      controller: _companyEmailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.done,
                      validator: (value) {
                        if (value != null &&
                            value.isNotEmpty &&
                            (!value.contains('@') || !value.contains('.'))) {
                          return 'Please enter a valid email';
                        }
                        return null;
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: SizedBox(
          width: double.infinity,
          child: AppButton.primary(
            text: _isLoading ? 'Updating...' : 'Update Profile',
            onPressed: _isLoading ? null : _updateProfile,
            icon: _isLoading ? null : Icons.save_rounded,
          ),
        ),
      ),
    );
  }

  // -- Helper Widgets --

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: context.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildAccountTypeBadge() {
    final isCompany = _accountType == 'company';
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.smd,
      ),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.1),
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.primary.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(
            isCompany ? Icons.business_rounded : Icons.person_rounded,
            color: AppColors.primary,
            size: AppIconSize.sm,
          ),
          SizedBox(width: AppSpacing.sm),
          Text(
            isCompany ? 'Company Account' : 'Individual Account',
            style: context.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
          const Spacer(),
          Icon(
            Icons.lock_outline_rounded,
            color: context.textTertiary,
            size: AppIconSize.xs,
          ),
        ],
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
            validator: (val) => val == null ? 'Please select an option' : null,
          ),
        ),
      ],
    );
  }

  Widget _buildProfilePictureUploader() {
    return Center(
      child: Column(
        children: [
          Stack(
            children: [
              Container(
                width: 120.w,
                height: 120.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      AppColors.primary.withOpacity(0.8),
                      AppColors.primary,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.3),
                      blurRadius: 20,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: ClipOval(child: _buildAvatarImage()),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    _pickImage();
                  },
                  child: Container(
                    padding: EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: context.backgroundColor,
                        width: 3,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.camera_alt_rounded,
                      color: Colors.black,
                      size: AppIconSize.xs,
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: AppSpacing.smd),
          Text(
            'Tap to change photo',
            style: context.textTheme.bodySmall?.copyWith(
              color: context.textTertiary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatarImage() {
    final double size = 120.w;

    if (_pickedImage != null) {
      return Image.file(
        File(_pickedImage!.path),
        width: size,
        height: size,
        fit: BoxFit.cover,
      );
    }

    if (_networkImageUrl != null && _networkImageUrl!.isNotEmpty) {
      return Image.network(
        _networkImageUrl!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            width: size,
            height: size,
            color: context.cardColor,
            child: Center(
              child: CircularProgressIndicator(
                value:
                    loadingProgress.expectedTotalBytes != null
                        ? loadingProgress.cumulativeBytesLoaded /
                            loadingProgress.expectedTotalBytes!
                        : null,
                color: AppColors.primary,
                strokeWidth: 2,
              ),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          return _buildDefaultAvatar(size);
        },
      );
    }

    return _buildDefaultAvatar(size);
  }

  Widget _buildDefaultAvatar(double size) {
    return Container(
      width: size,
      height: size,
      color: context.cardColor,
      child: Icon(
        Icons.person_rounded,
        color: context.textTertiary,
        size: AppIconSize.xl,
      ),
    );
  }
}
