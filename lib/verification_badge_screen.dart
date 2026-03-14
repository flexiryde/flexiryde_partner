import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'theme/app_theme.dart';
import 'services/verification_service.dart';

/// Multi-step Verification Badge Screen
/// Individual: Personal Info → ID Verification → Review & Submit
/// Company: Personal Info → ID Verification → Business Docs → Review & Submit
class VerificationBadgeScreen extends StatefulWidget {
  const VerificationBadgeScreen({super.key});

  @override
  State<VerificationBadgeScreen> createState() =>
      _VerificationBadgeScreenState();
}

class _VerificationBadgeScreenState extends State<VerificationBadgeScreen>
    with TickerProviderStateMixin {
  late PageController _pageController;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  int _currentStep = 0;
  bool _isLoading = true;
  bool _isSubmitting = false;
  String _status = 'none'; // none, pending, approved, rejected
  String? _rejectionReason;
  String _accountType = 'individual';

  // Step 1: Personal Info
  final _personalFormKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _dobController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();

  // Step 2: ID Verification
  final _idFormKey = GlobalKey<FormState>();
  final _idNumberController = TextEditingController();
  String? _selectedIdType;
  XFile? _idFrontImage;
  XFile? _idBackImage;
  XFile? _selfieImage;

  final List<String> _idTypes = [
    'National ID (NIN)',
    'Driver\'s License',
    'International Passport',
    'Voter\'s Card',
  ];

  // Step 3: Business Docs (company only)
  final _businessFormKey = GlobalKey<FormState>();
  final _companyNameController = TextEditingController();
  final _rcNumberController = TextEditingController();
  final _tinNumberController = TextEditingController();
  XFile? _cacCertImage;
  XFile? _proofOfAddressImage;

  // Uploaded URLs (tracked after upload)
  String? _idFrontUrl;
  String? _idBackUrl;
  String? _selfieUrl;
  String? _cacCertUrl;
  String? _proofOfAddressUrl;

  int get _totalSteps => _accountType == 'company' ? 4 : 3;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    _animationController.forward();
    _loadExistingData();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _animationController.dispose();
    _fullNameController.dispose();
    _dobController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _idNumberController.dispose();
    _companyNameController.dispose();
    _rcNumberController.dispose();
    _tinNumberController.dispose();
    super.dispose();
  }

  Future<void> _loadExistingData() async {
    try {
      // Get account type from partner profile
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final partnerDoc =
            await FirebaseFirestore.instance
                .collection('partners')
                .doc(user.uid)
                .get();
        if (partnerDoc.exists) {
          _accountType = partnerDoc.data()?['accountType'] ?? 'individual';
        }
      }

      // Check existing verification data
      final data = await VerificationService.getVerificationData();
      if (data != null) {
        setState(() {
          _status = data['status'] ?? 'none';
          _rejectionReason = data['rejectionReason'];
          // Pre-fill if resubmitting
          _fullNameController.text = data['fullName'] ?? '';
          _dobController.text = data['dateOfBirth'] ?? '';
          _phoneController.text = data['phone'] ?? '';
          _addressController.text = data['address'] ?? '';
          _idNumberController.text = data['idNumber'] ?? '';
          _selectedIdType = data['idType'];
          _idFrontUrl = data['idFrontUrl'];
          _idBackUrl = data['idBackUrl'];
          _selfieUrl = data['selfieUrl'];
          if (_accountType == 'company') {
            _companyNameController.text = data['companyName'] ?? '';
            _rcNumberController.text = data['rcNumber'] ?? '';
            _tinNumberController.text = data['tinNumber'] ?? '';
            _cacCertUrl = data['cacCertUrl'];
            _proofOfAddressUrl = data['proofOfAddressUrl'];
          }
        });
      }
    } catch (e) {
      debugPrint('Error loading verification data: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<XFile?> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      imageQuality: 80,
      maxWidth: 1200,
    );
    return picked;
  }

  void _showImageSourcePicker(Function(XFile) onPicked) {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder:
          (ctx) => Container(
            padding: EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color:
                  context.isDark
                      ? AppColors.darkSurface
                      : AppColors.lightSurface,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(AppSpacing.lg),
                topRight: Radius.circular(AppSpacing.lg),
              ),
            ),
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: context.textTertiary,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  SizedBox(height: AppSpacing.lg),
                  Text(
                    'Choose Photo Source',
                    style: context.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: AppSpacing.lg),
                  ListTile(
                    leading: Container(
                      padding: EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        borderRadius: AppRadius.smAll,
                      ),
                      child: Icon(Icons.camera_alt, color: AppColors.primary),
                    ),
                    title: Text('Camera', style: context.textTheme.bodyLarge),
                    subtitle: Text(
                      'Take a photo',
                      style: context.textTheme.bodySmall?.copyWith(
                        color: context.textSecondary,
                      ),
                    ),
                    onTap: () async {
                      Navigator.pop(ctx);
                      final img = await _pickImage(ImageSource.camera);
                      if (img != null) onPicked(img);
                    },
                  ),
                  ListTile(
                    leading: Container(
                      padding: EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        borderRadius: AppRadius.smAll,
                      ),
                      child: Icon(
                        Icons.photo_library,
                        color: AppColors.primary,
                      ),
                    ),
                    title: Text('Gallery', style: context.textTheme.bodyLarge),
                    subtitle: Text(
                      'Choose from gallery',
                      style: context.textTheme.bodySmall?.copyWith(
                        color: context.textSecondary,
                      ),
                    ),
                    onTap: () async {
                      Navigator.pop(ctx);
                      final img = await _pickImage(ImageSource.gallery);
                      if (img != null) onPicked(img);
                    },
                  ),
                ],
              ),
            ),
          ),
    );
  }

  bool _validateCurrentStep() {
    switch (_currentStep) {
      case 0:
        return _personalFormKey.currentState?.validate() ?? false;
      case 1:
        final idValid = _idFormKey.currentState?.validate() ?? false;
        if (!idValid) return false;
        if (_idFrontImage == null && _idFrontUrl == null) {
          _showError('Please upload the front of your ID');
          return false;
        }
        if (_idBackImage == null && _idBackUrl == null) {
          _showError('Please upload the back of your ID');
          return false;
        }
        if (_selfieImage == null && _selfieUrl == null) {
          _showError('Please take a selfie holding your ID');
          return false;
        }
        return true;
      case 2:
        if (_accountType == 'company') {
          final bizValid = _businessFormKey.currentState?.validate() ?? false;
          if (!bizValid) return false;
          if (_cacCertImage == null && _cacCertUrl == null) {
            _showError('Please upload your CAC certificate');
            return false;
          }
          return true;
        }
        return true; // Review step for individual
      default:
        return true;
    }
  }

  void _nextStep() {
    if (!_validateCurrentStep()) return;
    HapticFeedback.lightImpact();
    if (_currentStep < _totalSteps - 1) {
      setState(() => _currentStep++);
      _pageController.animateToPage(
        _currentStep,
        duration: AppDurations.medium,
        curve: Curves.easeInOut,
      );
    }
  }

  void _prevStep() {
    HapticFeedback.lightImpact();
    if (_currentStep > 0) {
      setState(() => _currentStep--);
      _pageController.animateToPage(
        _currentStep,
        duration: AppDurations.medium,
        curve: Curves.easeInOut,
      );
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.smAll),
        margin: EdgeInsets.all(AppSpacing.md),
      ),
    );
  }

  Future<void> _submitVerification() async {
    HapticFeedback.mediumImpact();
    setState(() => _isSubmitting = true);

    try {
      // Upload images
      if (_idFrontImage != null) {
        _idFrontUrl = await VerificationService.uploadVerificationDocument(
          File(_idFrontImage!.path),
          'id_front.jpg',
        );
      }
      if (_idBackImage != null) {
        _idBackUrl = await VerificationService.uploadVerificationDocument(
          File(_idBackImage!.path),
          'id_back.jpg',
        );
      }
      if (_selfieImage != null) {
        _selfieUrl = await VerificationService.uploadVerificationDocument(
          File(_selfieImage!.path),
          'selfie.jpg',
        );
      }
      if (_accountType == 'company') {
        if (_cacCertImage != null) {
          _cacCertUrl = await VerificationService.uploadVerificationDocument(
            File(_cacCertImage!.path),
            'cac_certificate.jpg',
          );
        }
        if (_proofOfAddressImage != null) {
          _proofOfAddressUrl =
              await VerificationService.uploadVerificationDocument(
                File(_proofOfAddressImage!.path),
                'proof_of_address.jpg',
              );
        }
      }

      // Build data map
      final data = <String, dynamic>{
        'accountType': _accountType,
        'fullName': _fullNameController.text.trim(),
        'dateOfBirth': _dobController.text.trim(),
        'phone': _phoneController.text.trim(),
        'address': _addressController.text.trim(),
        'idType': _selectedIdType,
        'idNumber': _idNumberController.text.trim(),
        'idFrontUrl': _idFrontUrl,
        'idBackUrl': _idBackUrl,
        'selfieUrl': _selfieUrl,
      };

      if (_accountType == 'company') {
        data.addAll({
          'companyName': _companyNameController.text.trim(),
          'rcNumber': _rcNumberController.text.trim(),
          'tinNumber': _tinNumberController.text.trim(),
          'cacCertUrl': _cacCertUrl,
          'proofOfAddressUrl': _proofOfAddressUrl,
        });
      }

      await VerificationService.submitVerification(data);

      // Send verification submitted email notification
      try {
        await FirebaseFunctions.instanceFor(
          region: 'us-central1',
        ).httpsCallable('sendVerificationSubmittedEmail').call();
      } catch (emailError) {
        debugPrint('Email notification error (non-blocking): $emailError');
      }

      if (mounted) {
        setState(() {
          _status = 'pending';
          _isSubmitting = false;
        });
        HapticFeedback.heavyImpact();
      }
    } catch (e) {
      debugPrint('Verification submission error: $e');
      if (mounted) {
        setState(() => _isSubmitting = false);
        _showError('Failed to submit verification. Please try again.');
      }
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
          'Verification',
          style: context.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _status == 'pending'
              ? _buildStatusScreen(
                icon: Icons.hourglass_top_rounded,
                iconColor: AppColors.primary,
                title: 'Verification Pending',
                subtitle:
                    'Your documents are being reviewed by our team.\nThis usually takes 24–48 hours.',
              )
              : _status == 'approved'
              ? _buildStatusScreen(
                icon: Icons.verified_rounded,
                iconColor: AppColors.primary,
                title: 'Verified Partner!',
                subtitle:
                    'Congratulations! Your account has been verified.\nA gold badge now appears beside your name.',
              )
              : _status == 'rejected'
              ? _buildRejectedScreen()
              : _buildFormFlow(),
    );
  }

  Widget _buildFormFlow() {
    return Column(
      children: [
        // Progress bar
        _buildProgressBar(),
        // Form pages
        Expanded(
          child: PageView(
            controller: _pageController,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              _buildPersonalInfoStep(),
              _buildIdVerificationStep(),
              if (_accountType == 'company') _buildBusinessDocsStep(),
              _buildReviewStep(),
            ],
          ),
        ),
        // Bottom buttons
        _buildBottomButtons(),
      ],
    );
  }

  Widget _buildProgressBar() {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Column(
        children: [
          Row(
            children: List.generate(_totalSteps, (index) {
              final isActive = index == _currentStep;
              final isCompleted = index < _currentStep;
              return Expanded(
                child: Container(
                  height: 3,
                  margin: EdgeInsets.only(
                    right: index < _totalSteps - 1 ? AppSpacing.xs : 0,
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
          SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _stepTitle(_currentStep),
                style: context.textTheme.labelMedium?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                'Step ${_currentStep + 1} of $_totalSteps',
                style: context.textTheme.labelSmall?.copyWith(
                  color: context.textTertiary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _stepTitle(int step) {
    if (_accountType == 'company') {
      switch (step) {
        case 0:
          return 'Personal Information';
        case 1:
          return 'ID Verification';
        case 2:
          return 'Business Documents';
        case 3:
          return 'Review & Submit';
        default:
          return '';
      }
    } else {
      switch (step) {
        case 0:
          return 'Personal Information';
        case 1:
          return 'ID Verification';
        case 2:
          return 'Review & Submit';
        default:
          return '';
      }
    }
  }

  // ==============================
  // STEP 1: Personal Information
  // ==============================
  Widget _buildPersonalInfoStep() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(AppSpacing.lg),
      child: Form(
        key: _personalFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStepHeader(
              'Personal Information',
              'Provide your legal name and contact details as they appear on your ID.',
            ),
            SizedBox(height: AppSpacing.lg),
            _buildInputField(
              label: 'Full Legal Name',
              hint: 'As shown on your ID',
              controller: _fullNameController,
              icon: Icons.person_outline,
              validator:
                  (v) => v == null || v.isEmpty ? 'Enter your full name' : null,
            ),
            SizedBox(height: AppSpacing.md),
            _buildInputField(
              label: 'Date of Birth',
              hint: 'DD/MM/YYYY',
              controller: _dobController,
              icon: Icons.calendar_today_outlined,
              keyboardType: TextInputType.datetime,
              readOnly: true,
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: DateTime(1990),
                  firstDate: DateTime(1940),
                  lastDate: DateTime.now().subtract(const Duration(days: 6570)),
                  builder: (context, child) {
                    return Theme(
                      data: Theme.of(context).copyWith(
                        colorScheme: ColorScheme.dark(
                          primary: AppColors.primary,
                          surface:
                              context.isDark
                                  ? AppColors.darkSurface
                                  : AppColors.lightSurface,
                        ),
                      ),
                      child: child!,
                    );
                  },
                );
                if (picked != null) {
                  _dobController.text =
                      '${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}';
                }
              },
              validator:
                  (v) =>
                      v == null || v.isEmpty
                          ? 'Enter your date of birth'
                          : null,
            ),
            SizedBox(height: AppSpacing.md),
            _buildInputField(
              label: 'Phone Number',
              hint: '+234 0700 100 1000',
              controller: _phoneController,
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              validator:
                  (v) =>
                      v == null || v.isEmpty ? 'Enter your phone number' : null,
            ),
            SizedBox(height: AppSpacing.md),
            _buildInputField(
              label: 'Residential Address',
              hint: 'Full address',
              controller: _addressController,
              icon: Icons.location_on_outlined,
              maxLines: 2,
              validator:
                  (v) => v == null || v.isEmpty ? 'Enter your address' : null,
            ),
          ],
        ),
      ),
    );
  }

  // ==============================
  // STEP 2: ID Verification
  // ==============================
  Widget _buildIdVerificationStep() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(AppSpacing.lg),
      child: Form(
        key: _idFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStepHeader(
              'ID Verification',
              'Upload clear photos of a valid government-issued ID.',
            ),
            SizedBox(height: AppSpacing.lg),
            // ID Type dropdown
            _buildDropdownField(
              label: 'ID Type',
              value: _selectedIdType,
              items: _idTypes,
              onChanged: (v) => setState(() => _selectedIdType = v),
              validator: (v) => v == null ? 'Select an ID type' : null,
            ),
            SizedBox(height: AppSpacing.md),
            _buildInputField(
              label: 'ID Number',
              hint: 'Enter your ID number',
              controller: _idNumberController,
              icon: Icons.badge_outlined,
              validator:
                  (v) => v == null || v.isEmpty ? 'Enter your ID number' : null,
            ),
            SizedBox(height: AppSpacing.lg),
            // Upload areas
            _buildUploadCard(
              label: 'ID Front',
              description:
                  'Take or upload a clear photo of the front of your ID',
              icon: Icons.credit_card,
              image: _idFrontImage,
              existingUrl: _idFrontUrl,
              onPick: (img) => setState(() => _idFrontImage = img),
            ),
            SizedBox(height: AppSpacing.md),
            _buildUploadCard(
              label: 'ID Back',
              description:
                  'Take or upload a clear photo of the back of your ID',
              icon: Icons.credit_card,
              image: _idBackImage,
              existingUrl: _idBackUrl,
              onPick: (img) => setState(() => _idBackImage = img),
            ),
            SizedBox(height: AppSpacing.md),
            _buildUploadCard(
              label: 'Selfie with ID',
              description:
                  'Take a selfie while holding your ID next to your face',
              icon: Icons.face_retouching_natural,
              image: _selfieImage,
              existingUrl: _selfieUrl,
              onPick: (img) => setState(() => _selfieImage = img),
            ),
          ],
        ),
      ),
    );
  }

  // ==============================
  // STEP 3: Business Documents (Company only)
  // ==============================
  Widget _buildBusinessDocsStep() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(AppSpacing.lg),
      child: Form(
        key: _businessFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStepHeader(
              'Business Documents',
              'Provide your company registration details and supporting documents.',
            ),
            SizedBox(height: AppSpacing.lg),
            _buildInputField(
              label: 'Company Name',
              hint: 'Registered company name',
              controller: _companyNameController,
              icon: Icons.business_outlined,
              validator:
                  (v) => v == null || v.isEmpty ? 'Enter company name' : null,
            ),
            SizedBox(height: AppSpacing.md),
            _buildInputField(
              label: 'RC Number (CAC Registration)',
              hint: 'e.g. RC123456',
              controller: _rcNumberController,
              icon: Icons.numbers,
              validator:
                  (v) => v == null || v.isEmpty ? 'Enter RC number' : null,
            ),
            SizedBox(height: AppSpacing.md),
            _buildInputField(
              label: 'Tax Identification Number (TIN)',
              hint: 'Optional',
              controller: _tinNumberController,
              icon: Icons.receipt_long_outlined,
            ),
            SizedBox(height: AppSpacing.lg),
            _buildUploadCard(
              label: 'CAC Certificate',
              description:
                  'Upload a clear photo or scan of your CAC certificate',
              icon: Icons.description_outlined,
              image: _cacCertImage,
              existingUrl: _cacCertUrl,
              onPick: (img) => setState(() => _cacCertImage = img),
            ),
            SizedBox(height: AppSpacing.md),
            _buildUploadCard(
              label: 'Proof of Address (Optional)',
              description: 'Utility bill or bank statement (last 3 months)',
              icon: Icons.home_outlined,
              image: _proofOfAddressImage,
              existingUrl: _proofOfAddressUrl,
              onPick: (img) => setState(() => _proofOfAddressImage = img),
            ),
          ],
        ),
      ),
    );
  }

  // ==============================
  // REVIEW STEP
  // ==============================
  Widget _buildReviewStep() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepHeader(
            'Review & Submit',
            'Please review your information before submitting.',
          ),
          SizedBox(height: AppSpacing.lg),

          // Personal Info Summary
          _buildReviewSection('Personal Information', [
            _reviewItem('Full Name', _fullNameController.text),
            _reviewItem('Date of Birth', _dobController.text),
            _reviewItem('Phone', _phoneController.text),
            _reviewItem('Address', _addressController.text),
          ]),
          SizedBox(height: AppSpacing.md),

          // ID Summary
          _buildReviewSection('ID Verification', [
            _reviewItem('ID Type', _selectedIdType ?? '—'),
            _reviewItem('ID Number', _idNumberController.text),
            _reviewItem(
              'ID Front',
              _idFrontImage != null || _idFrontUrl != null
                  ? '✅ Uploaded'
                  : '❌ Missing',
            ),
            _reviewItem(
              'ID Back',
              _idBackImage != null || _idBackUrl != null
                  ? '✅ Uploaded'
                  : '❌ Missing',
            ),
            _reviewItem(
              'Selfie with ID',
              _selfieImage != null || _selfieUrl != null
                  ? '✅ Uploaded'
                  : '❌ Missing',
            ),
          ]),

          if (_accountType == 'company') ...[
            SizedBox(height: AppSpacing.md),
            _buildReviewSection('Business Documents', [
              _reviewItem('Company Name', _companyNameController.text),
              _reviewItem('RC Number', _rcNumberController.text),
              _reviewItem(
                'TIN',
                _tinNumberController.text.isEmpty
                    ? '—'
                    : _tinNumberController.text,
              ),
              _reviewItem(
                'CAC Certificate',
                _cacCertImage != null || _cacCertUrl != null
                    ? '✅ Uploaded'
                    : '❌ Missing',
              ),
              _reviewItem(
                'Proof of Address',
                _proofOfAddressImage != null || _proofOfAddressUrl != null
                    ? '✅ Uploaded'
                    : 'Not provided',
              ),
            ]),
          ],

          SizedBox(height: AppSpacing.lg),
          // Disclaimer
          Container(
            padding: EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.08),
              borderRadius: AppRadius.mdAll,
              border: Border.all(color: AppColors.primary.withOpacity(0.2)),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: AppColors.primary,
                  size: AppIconSize.sm,
                ),
                SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'By submitting, you confirm that all information and documents provided are accurate and belong to you.',
                    style: context.textTheme.bodySmall?.copyWith(
                      color: context.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==============================
  // STATUS SCREENS
  // ==============================
  Widget _buildStatusScreen({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
  }) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.xxl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.all(AppSpacing.xl),
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: AppIconSize.xxl),
              ),
              SizedBox(height: AppSpacing.xl),
              Text(
                title,
                style: context.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: AppSpacing.md),
              Text(
                subtitle,
                style: context.textTheme.bodyLarge?.copyWith(
                  color: context.textSecondary,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: AppSpacing.xxl),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    Navigator.pop(context);
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: context.textPrimary,
                    side: BorderSide(color: context.dividerColor),
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.mdAll,
                    ),
                  ),
                  child: const Text('Go Back'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRejectedScreen() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.xxl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.all(AppSpacing.xl),
                decoration: BoxDecoration(
                  color: AppColors.error.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.cancel_outlined,
                  color: AppColors.error,
                  size: AppIconSize.xxl,
                ),
              ),
              SizedBox(height: AppSpacing.xl),
              Text(
                'Verification Rejected',
                style: context.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: AppSpacing.md),
              Text(
                'Your verification was not approved.',
                style: context.textTheme.bodyLarge?.copyWith(
                  color: context.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              if (_rejectionReason != null && _rejectionReason!.isNotEmpty) ...[
                SizedBox(height: AppSpacing.md),
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.error.withOpacity(0.08),
                    borderRadius: AppRadius.mdAll,
                    border: Border.all(color: AppColors.error.withOpacity(0.2)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Reason:',
                        style: context.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.error,
                        ),
                      ),
                      SizedBox(height: AppSpacing.xs),
                      Text(
                        _rejectionReason!,
                        style: context.textTheme.bodyMedium?.copyWith(
                          color: context.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              SizedBox(height: AppSpacing.xxl),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    setState(() {
                      _status = 'none';
                      _currentStep = 0;
                    });
                    _pageController.jumpToPage(0);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.black,
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.mdAll,
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Resubmit Verification',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              SizedBox(height: AppSpacing.md),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Go Back',
                  style: TextStyle(color: context.textSecondary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==============================
  // BOTTOM NAVIGATION BUTTONS
  // ==============================
  Widget _buildBottomButtons() {
    final isLastStep = _currentStep == _totalSteps - 1;

    return Container(
      padding: EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: context.backgroundColor,
        border: Border(
          top: BorderSide(color: context.dividerColor, width: 0.5),
        ),
      ),
      child: SafeArea(
        child: Row(
          children: [
            if (_currentStep > 0)
              Expanded(
                child: OutlinedButton(
                  onPressed: _prevStep,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: context.textPrimary,
                    side: BorderSide(color: context.dividerColor),
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.mdAll,
                    ),
                  ),
                  child: const Text('Back'),
                ),
              ),
            if (_currentStep > 0) SizedBox(width: AppSpacing.md),
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed:
                    _isSubmitting
                        ? null
                        : (isLastStep ? _submitVerification : _nextStep),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.black,
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                  shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
                  elevation: 0,
                ),
                child:
                    _isSubmitting
                        ? SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.black,
                          ),
                        )
                        : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              isLastStep ? 'Submit Verification' : 'Continue',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (!isLastStep) ...[
                              SizedBox(width: AppSpacing.xs),
                              const Icon(Icons.arrow_forward_rounded, size: 18),
                            ],
                          ],
                        ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==============================
  // REUSABLE COMPONENTS
  // ==============================
  Widget _buildStepHeader(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: context.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: AppSpacing.xs),
        Text(
          subtitle,
          style: context.textTheme.bodyMedium?.copyWith(
            color: context.textSecondary,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildInputField({
    required String label,
    required String hint,
    required TextEditingController controller,
    IconData? icon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
    int maxLines = 1,
    bool readOnly = false,
    VoidCallback? onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: AppSpacing.xs),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          readOnly: readOnly,
          onTap: onTap,
          style: TextStyle(color: context.textPrimary),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: context.textTertiary),
            prefixIcon:
                icon != null
                    ? Icon(
                      icon,
                      color: context.textTertiary,
                      size: AppIconSize.sm,
                    )
                    : null,
            filled: true,
            fillColor: context.cardColor,
            border: OutlineInputBorder(
              borderRadius: AppRadius.mdAll,
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: AppRadius.mdAll,
              borderSide: BorderSide(color: AppColors.primary, width: 2),
            ),
            contentPadding: EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.smd,
            ),
          ),
          validator: validator,
        ),
      ],
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: AppSpacing.xs),
        DropdownButtonFormField<String>(
          value: value,
          items:
              items
                  .map(
                    (t) => DropdownMenuItem(
                      value: t,
                      child: Text(
                        t,
                        style: TextStyle(color: context.textPrimary),
                      ),
                    ),
                  )
                  .toList(),
          onChanged: onChanged,
          dropdownColor:
              context.isDark ? AppColors.darkSurface : AppColors.lightSurface,
          style: TextStyle(color: context.textPrimary),
          decoration: InputDecoration(
            filled: true,
            fillColor: context.cardColor,
            border: OutlineInputBorder(
              borderRadius: AppRadius.mdAll,
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: AppRadius.mdAll,
              borderSide: BorderSide(color: AppColors.primary, width: 2),
            ),
            contentPadding: EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.smd,
            ),
          ),
          validator: validator,
        ),
      ],
    );
  }

  Widget _buildUploadCard({
    required String label,
    required String description,
    required IconData icon,
    required XFile? image,
    String? existingUrl,
    required Function(XFile) onPick,
  }) {
    final hasImage =
        image != null || (existingUrl != null && existingUrl.isNotEmpty);

    return GestureDetector(
      onTap: () => _showImageSourcePicker(onPick),
      child: Container(
        padding: EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: context.cardColor,
          borderRadius: AppRadius.mdAll,
          border: Border.all(
            color:
                hasImage
                    ? AppColors.success.withOpacity(0.5)
                    : context.dividerColor,
            width: hasImage ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            // Thumbnail or icon
            Container(
              width: 56.w,
              height: 56.w,
              decoration: BoxDecoration(
                borderRadius: AppRadius.smAll,
                color:
                    hasImage
                        ? AppColors.success.withOpacity(0.1)
                        : context.dividerColor.withOpacity(0.3),
              ),
              child:
                  image != null
                      ? ClipRRect(
                        borderRadius: AppRadius.smAll,
                        child: Image.file(
                          File(image.path),
                          fit: BoxFit.cover,
                          width: 56.w,
                          height: 56.w,
                        ),
                      )
                      : existingUrl != null && existingUrl.isNotEmpty
                      ? ClipRRect(
                        borderRadius: AppRadius.smAll,
                        child: Image.network(
                          existingUrl,
                          fit: BoxFit.cover,
                          width: 56.w,
                          height: 56.w,
                          errorBuilder:
                              (_, __, ___) => Icon(
                                icon,
                                color: context.textTertiary,
                                size: AppIconSize.md,
                              ),
                        ),
                      )
                      : Icon(
                        icon,
                        color: context.textTertiary,
                        size: AppIconSize.md,
                      ),
            ),
            SizedBox(width: AppSpacing.md),
            // Labels
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        label,
                        style: context.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (hasImage) ...[
                        SizedBox(width: AppSpacing.xs),
                        Icon(
                          Icons.check_circle,
                          color: AppColors.success,
                          size: 16.w,
                        ),
                      ],
                    ],
                  ),
                  SizedBox(height: 2),
                  Text(
                    hasImage ? 'Tap to replace' : description,
                    style: context.textTheme.bodySmall?.copyWith(
                      color: context.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.cloud_upload_outlined,
              color: context.textTertiary,
              size: AppIconSize.sm,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewSection(String title, List<Widget> items) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: AppRadius.mdAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: context.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          SizedBox(height: AppSpacing.sm),
          ...items,
        ],
      ),
    );
  }

  Widget _reviewItem(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: AppSpacing.xxs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120.w,
            child: Text(
              label,
              style: context.textTheme.bodySmall?.copyWith(
                color: context.textTertiary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style: context.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
