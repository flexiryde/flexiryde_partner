import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../models/driver.dart';
import '../services/driver_service.dart';
import '../theme/app_theme.dart';
import '../theme/app_widgets.dart';

class AddEditDriverScreen extends StatefulWidget {
  final Driver? driver; // If null, we are adding. If not null, we are editing.

  const AddEditDriverScreen({super.key, this.driver});

  @override
  State<AddEditDriverScreen> createState() => _AddEditDriverScreenState();
}

class _AddEditDriverScreenState extends State<AddEditDriverScreen> {
  final _formKey = GlobalKey<FormState>();
  final _partnerId = FirebaseAuth.instance.currentUser?.uid ?? '';

  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;
  late TextEditingController _passwordController; // Only used when adding
  late TextEditingController _confirmPasswordController;
  late TextEditingController _licenseNumberController;

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  bool _isLoading = false;
  bool _isActive = true;
  File? _selectedImage;
  File? _selectedLicenseImage;
  DateTime? _licenseExpiryDate;
  final ImagePicker _picker = ImagePicker();

  bool get isEditing => widget.driver != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.driver?.fullName ?? '',
    );
    _phoneController = TextEditingController(
      text: widget.driver?.phoneNumber ?? '',
    );
    _emailController = TextEditingController(text: widget.driver?.email ?? '');
    _passwordController = TextEditingController();
    _confirmPasswordController = TextEditingController();
    _licenseNumberController = TextEditingController(
      text: widget.driver?.driverLicenseNumber ?? '',
    );
    _licenseExpiryDate = widget.driver?.driverLicenseExpiry;
    _isActive = widget.driver?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _licenseNumberController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
      });
    }
  }

  Future<void> _pickLicenseImage() async {
    final pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _selectedLicenseImage = File(pickedFile.path);
      });
    }
  }

  Future<void> _selectExpiryDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _licenseExpiryDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2101),
    );
    if (picked != null && picked != _licenseExpiryDate) {
      setState(() {
        _licenseExpiryDate = picked;
      });
    }
  }

  Future<void> _saveDriver() async {
    if (!_formKey.currentState!.validate()) return;

    if (!isEditing && _licenseExpiryDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please select a license expiry date'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() => _isLoading = true);

    try {
      if (isEditing) {
        // Upload images if changed
        String? profileUrl = widget.driver!.profilePictureUrl;
        if (_selectedImage != null) {
          profileUrl = await DriverService.uploadDriverImage(
            _selectedImage!,
            widget.driver!.id,
            'profile',
          );
        }

        String? licenseUrl = widget.driver!.driverLicenseUrl;
        if (_selectedLicenseImage != null) {
          licenseUrl = await DriverService.uploadDriverImage(
            _selectedLicenseImage!,
            widget.driver!.id,
            'license',
          );
        }

        // Update existing
        final updated = widget.driver!.copyWith(
          fullName: _nameController.text.trim(),
          phoneNumber: _phoneController.text.trim(),
          email: _emailController.text.trim(),
          driverLicenseNumber: _licenseNumberController.text.trim(),
          driverLicenseExpiry: _licenseExpiryDate,
          profilePictureUrl: profileUrl,
          driverLicenseUrl: licenseUrl,
          isActive: _isActive,
        );
        await DriverService.updateDriver(updated);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Driver updated successfully'),
              backgroundColor: AppColors.success,
            ),
          );
          Navigator.pop(context);
        }
      } else {
        // Create new
        final newDriverId = await DriverService.createDriverAccount(
          partnerId: _partnerId,
          fullName: _nameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
          phoneNumber: _phoneController.text.trim(),
          driverLicenseNumber: _licenseNumberController.text.trim(),
          driverLicenseExpiry: _licenseExpiryDate,
        );

        // Upload documents for the new driver
        bool needsUpdate = false;
        String? profileUrl;
        String? licenseUrl;

        if (_selectedImage != null) {
          profileUrl = await DriverService.uploadDriverImage(
            _selectedImage!,
            newDriverId,
            'profile',
          );
          needsUpdate = true;
        }

        if (_selectedLicenseImage != null) {
          licenseUrl = await DriverService.uploadDriverImage(
            _selectedLicenseImage!,
            newDriverId,
            'license',
          );
          needsUpdate = true;
        }

        if (needsUpdate) {
          await FirebaseFirestore.instance
              .collection('drivers')
              .doc(newDriverId)
              .update({
                if (profileUrl != null) 'profilePictureUrl': profileUrl,
                if (licenseUrl != null) 'driverLicenseUrl': licenseUrl,
              });
        }

        // Send driver submitted email notification
        try {
          await FirebaseFunctions.instanceFor(region: 'us-central1')
              .httpsCallable('sendDriverSubmittedEmail')
              .call({'driverName': _nameController.text.trim()});
        } catch (emailError) {
          debugPrint('Email notification error (non-blocking): $emailError');
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Driver added successfully'),
              backgroundColor: AppColors.success,
            ),
          );
          Navigator.pop(context);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteDriver() async {
    setState(() => _isLoading = true);
    try {
      await DriverService.deleteDriver(widget.driver!.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Driver deleted'),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.pop(context);
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(
              'Delete Driver',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            content: Text(
              'Are you sure you want to remove this driver from your fleet?',
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(
                  'Cancel',
                  style: TextStyle(
                    color: Theme.of(context).textTheme.bodyMedium?.color,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text('Delete', style: TextStyle(color: AppColors.error)),
              ),
            ],
          ),
    );

    if (confirmed == true && isEditing) {
      _deleteDriver();
    }
  }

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
          isEditing ? 'Edit Driver' : 'Add New Driver',
          style: Theme.of(
            context,
          ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions:
            isEditing
                ? [
                  IconButton(
                    icon: Icon(Icons.delete_outline, color: AppColors.error),
                    onPressed: _isLoading ? null : _confirmDelete,
                  ),
                ]
                : null,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(AppSpacing.lg),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Profile Picture Picker
                Center(
                  child: GestureDetector(
                    onTap: _pickImage,
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color:
                            isDark
                                ? AppColors.darkSurface
                                : AppColors.lightSurface,
                        border: Border.all(color: AppColors.primary, width: 2),
                        image:
                            _selectedImage != null
                                ? DecorationImage(
                                  image: FileImage(_selectedImage!),
                                  fit: BoxFit.cover,
                                )
                                : (widget
                                            .driver
                                            ?.profilePictureUrl
                                            ?.isNotEmpty ==
                                        true
                                    ? DecorationImage(
                                      image: NetworkImage(
                                        widget.driver!.profilePictureUrl!,
                                      ),
                                      fit: BoxFit.cover,
                                    )
                                    : null),
                      ),
                      child:
                          _selectedImage == null &&
                                  (widget.driver?.profilePictureUrl?.isEmpty ??
                                      true)
                              ? Icon(
                                Icons.add_a_photo,
                                color: AppColors.primary,
                                size: AppIconSize.lg,
                              )
                              : null,
                    ),
                  ),
                ),
                SizedBox(height: AppSpacing.sm),
                Center(
                  child: Text(
                    'Driver Photo',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color:
                          isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                    ),
                  ),
                ),
                SizedBox(height: AppSpacing.xl),

                AppTextField(
                  label: 'Full Name',
                  hint: 'Enter driver name',
                  controller: _nameController,
                  validator: (v) => v!.isEmpty ? 'Name is required' : null,
                  prefixIcon: Icon(Icons.person_outline),
                ),
                SizedBox(height: AppSpacing.md),

                AppTextField(
                  label: 'Phone Number',
                  hint: 'Enter phone number',
                  controller: _phoneController,
                  validator: (v) => v!.isEmpty ? 'Phone is required' : null,
                  keyboardType: TextInputType.phone,
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                SizedBox(height: AppSpacing.md),

                AppTextField(
                  label: 'Email Address',
                  hint: 'driver@example.com',
                  controller: _emailController,
                  validator:
                      (v) =>
                          v!.isEmpty || !v.contains('@')
                              ? 'Valid email required'
                              : null,
                  keyboardType: TextInputType.emailAddress,
                  prefixIcon: Icon(Icons.email_outlined),
                ),
                SizedBox(height: AppSpacing.md),

                AppTextField(
                  label: 'Driver License Number',
                  hint: 'Enter license number',
                  controller: _licenseNumberController,
                  validator:
                      (v) => v!.isEmpty ? 'License number is required' : null,
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
                SizedBox(height: AppSpacing.md),

                // Expiry Date Field
                GestureDetector(
                  onTap: () => _selectExpiryDate(context),
                  child: AbsorbPointer(
                    child: AppTextField(
                      label: 'License Expiry Date',
                      hint:
                          _licenseExpiryDate == null
                              ? 'Select expiry date'
                              : DateFormat(
                                'MMM dd, yyyy',
                              ).format(_licenseExpiryDate!),
                      validator:
                          (v) =>
                              _licenseExpiryDate == null && v!.isEmpty
                                  ? 'Expiry date is required'
                                  : null,
                      prefixIcon: Icon(Icons.calendar_today_outlined),
                    ),
                  ),
                ),
                SizedBox(height: AppSpacing.md),

                // License Image Upload
                Text(
                  'Driver License Image',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: AppSpacing.sm),
                GestureDetector(
                  onTap: _pickLicenseImage,
                  child: Container(
                    height: 150,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color:
                          isDark
                              ? AppColors.darkSurface
                              : AppColors.lightSurface,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                        color:
                            _selectedLicenseImage == null &&
                                    (widget.driver?.driverLicenseUrl?.isEmpty ??
                                        true)
                                ? AppColors.primary.withOpacity(0.5)
                                : Colors.transparent,
                        width: 1,
                      ),
                      image:
                          _selectedLicenseImage != null
                              ? DecorationImage(
                                image: FileImage(_selectedLicenseImage!),
                                fit: BoxFit.cover,
                              )
                              : (widget.driver?.driverLicenseUrl?.isNotEmpty ==
                                      true
                                  ? DecorationImage(
                                    image: NetworkImage(
                                      widget.driver!.driverLicenseUrl!,
                                    ),
                                    fit: BoxFit.cover,
                                  )
                                  : null),
                    ),
                    child:
                        _selectedLicenseImage == null &&
                                (widget.driver?.driverLicenseUrl?.isEmpty ??
                                    true)
                            ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_photo_alternate_outlined,
                                  color: AppColors.primary,
                                  size: 40,
                                ),
                                SizedBox(height: AppSpacing.xs),
                                Text(
                                  'Tap to upload license image',
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(color: AppColors.primary),
                                ),
                              ],
                            )
                            : null,
                  ),
                ),
                SizedBox(height: AppSpacing.xl),

                if (!isEditing) ...[
                  AppTextField(
                    label: 'Password',
                    hint: 'Create password for driver to login',
                    controller: _passwordController,
                    validator:
                        (v) =>
                            v!.length < 6
                                ? 'Password must be at least 6 chars'
                                : null,
                    obscureText: _obscurePassword,
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off
                            : Icons.visibility,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                    ),
                  ),
                  SizedBox(height: AppSpacing.md),
                  AppTextField(
                    label: 'Confirm Password',
                    hint: 'Re-enter password',
                    controller: _confirmPasswordController,
                    validator: (v) {
                      if (v == null || v.isEmpty) {
                        return 'Please confirm password';
                      }
                      if (v != _passwordController.text) {
                        return 'Passwords do not match';
                      }
                      return null;
                    },
                    obscureText: _obscureConfirmPassword,
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureConfirmPassword
                            ? Icons.visibility_off
                            : Icons.visibility,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscureConfirmPassword = !_obscureConfirmPassword;
                        });
                      },
                    ),
                  ),
                  SizedBox(height: AppSpacing.sm),
                  Text(
                    'The driver will use their Email & Password to log into their Dashboard via the Partner App "Driver" tab.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color:
                          isDark
                              ? AppColors.darkTextTertiary
                              : AppColors.lightTextTertiary,
                    ),
                  ),
                  SizedBox(height: AppSpacing.xl),
                ],

                if (isEditing) ...[
                  SizedBox(height: AppSpacing.lg),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'Driver is Active',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      'Inactive drivers cannot log in or be assigned rides',
                    ),
                    value: _isActive,
                    onChanged: (val) => setState(() => _isActive = val),
                    activeColor: AppColors.primary,
                  ),
                  SizedBox(height: AppSpacing.xl),
                ],

                SizedBox(height: AppSpacing.xl),
                AppButton.primary(
                  text: isEditing ? 'Save Changes' : 'Create Driver Account',
                  onPressed: _isLoading ? null : _saveDriver,
                  isLoading: _isLoading,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
