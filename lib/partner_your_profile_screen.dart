import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'theme/app_theme.dart';

enum AccountType { individual, company }

// --- Partner Your Profile Screen Widget ---
class PartnerYourProfileScreen extends StatefulWidget {
  const PartnerYourProfileScreen({super.key});

  @override
  State<PartnerYourProfileScreen> createState() => _PartnerYourProfileScreenState();
}

class _PartnerYourProfileScreenState extends State<PartnerYourProfileScreen> with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  
  // Controllers for all fields
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _companyNameController = TextEditingController();
  final _companyRegNumberController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneCountryCodeController = TextEditingController(text: '+234'); // Default to Nigeria's code
  final _phoneController = TextEditingController();
  
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  AccountType _accountType = AccountType.individual;
  String? _selectedCountry;
  String? _selectedState;
  String? _selectedCity;
  String _phoneCountryCode = '+234';
  
  bool _isLoading = false;
  XFile? _pickedImage;
  String? _networkImageUrl;

  // Dummy list of countries and other data for the dropdowns
  final List<String> _countries = ['Nigeria', 'United States', 'Canada', 'United Kingdom', 'Ghana', 'South Africa'];
  final List<String> _states = ['Lagos', 'Abuja', 'Rivers', 'California', 'Ontario', 'London'];
  final List<String> _cities = ['Ikeja', 'Victoria Island', 'Lekki', 'Abuja Central', 'Port Harcourt'];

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
    ).animate(CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic));
    
    _animationController.forward();
    _loadPartnerData();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _companyNameController.dispose();
    _companyRegNumberController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadPartnerData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final doc = await FirebaseFirestore.instance.collection('partners').doc(user.uid).get();
    if (doc.exists && doc.data() != null) {
      final data = doc.data()!;
      _firstNameController.text = data['firstName'] ?? '';
      _lastNameController.text = data['lastName'] ?? '';
      _companyNameController.text = data['companyName'] ?? '';
      _companyRegNumberController.text = data['companyRegNumber'] ?? '';
      _emailController.text = data['email'] ?? user.email ?? '';
      _addressController.text = data['address'] ?? '';
      
      // Handle phone number parsing
      String fullPhone = data['phone'] ?? '+234';
      if(fullPhone.startsWith('+234')) {
        _phoneCountryCode = '+234';
        _phoneController.text = fullPhone.substring(4);
      } else {
         _phoneController.text = fullPhone;
      }
      
      setState(() {
        _accountType = (data['accountType'] == 'company') ? AccountType.company : AccountType.individual;
        _selectedCountry = data['country'];
        _selectedState = data['state'];
        _selectedCity = data['city'];
        _networkImageUrl = data['avatarUrl'];
      });
    }
  }

  Future<void> _pickImage() async {
    final image = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 70);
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
        final ref = FirebaseStorage.instance.ref('partner_avatars/${user.uid}$fileExtension');
        await ref.putFile(File(_pickedImage!.path));
        newAvatarUrl = await ref.getDownloadURL();
      }

      final updatedData = {
        'firstName': _firstNameController.text.trim(),
        'lastName': _lastNameController.text.trim(),
        'companyName': _companyNameController.text.trim(),
        'companyRegNumber': _companyRegNumberController.text.trim(),
        'country': _selectedCountry,
        'state': _selectedState,
        'city': _selectedCity,
        'address': _addressController.text.trim(),
        'phone': '$_phoneCountryCode${_phoneController.text.trim()}',
        'avatarUrl': newAvatarUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      
      await FirebaseFirestore.instance.collection('partners').doc(user.uid).set(updatedData, SetOptions(merge: true));
      await user.updateDisplayName('${_firstNameController.text} ${_lastNameController.text}');
      if (newAvatarUrl != null) {
        await user.updatePhotoURL(newAvatarUrl);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Profile updated successfully!'),
          backgroundColor: AppTheme.successColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      Navigator.of(context).pop();

    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update profile: $e'),
          backgroundColor: AppTheme.errorColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text(
          'Your Profile',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: AppTheme.textPrimary),
        actions: [
          IconButton(
            icon: Icon(Icons.close, color: AppTheme.textPrimary),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      body: SlideTransition(
        position: _slideAnimation,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20.0, 16, 20.0, 100),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildProfilePictureUploader(),
                  const SizedBox(height: 32),
                  _buildSectionTitle('Personal Information'),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: _buildTextField(label: 'First Name', controller: _firstNameController)),
                      const SizedBox(width: 12),
                      Expanded(child: _buildTextField(label: 'Last Name', controller: _lastNameController)),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _buildDropdownField<AccountType>(
                    label: 'Account Type',
                    value: _accountType,
                    items: AccountType.values.map((type) => DropdownMenuItem(
                      value: type, 
                      child: Text(
                        type == AccountType.individual ? 'Individual' : 'Company',
                        style: TextStyle(color: AppTheme.textPrimary),
                      )
                    )).toList(),
                    onChanged: (value) => setState(() => _accountType = value ?? AccountType.individual),
                  ),
                  if (_accountType == AccountType.company) ...[
                    const SizedBox(height: 20),
                    _buildSectionTitle('Company Information'),
                    const SizedBox(height: 16),
                    _buildTextField(label: 'Company Name', controller: _companyNameController, isRequired: _accountType == AccountType.company),
                    const SizedBox(height: 16),
                    _buildTextField(label: 'Registration Number (Optional)', controller: _companyRegNumberController, isRequired: false),
                  ],
                  const SizedBox(height: 20),
                  _buildSectionTitle('Contact Information'),
                  const SizedBox(height: 16),
                  _buildTextField(label: 'Email Address', controller: _emailController, keyboardType: TextInputType.emailAddress, enabled: false),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 2, 
                        child: _buildTextField(
                          label: 'Country Code', 
                          controller: _phoneCountryCodeController,
                          prefixText: '+',
                        )
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 5, 
                        child: _buildTextField(
                          label: 'Phone Number', 
                          controller: _phoneController, 
                          keyboardType: TextInputType.phone, 
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly]
                        )
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _buildSectionTitle('Location'),
                  const SizedBox(height: 16),
                  _buildDropdownField<String>(
                    label: 'Country', 
                    value: _selectedCountry, 
                    items: _countries.map((c) => DropdownMenuItem(
                      value: c, 
                      child: Text(c, style: TextStyle(color: AppTheme.textPrimary))
                    )).toList(), 
                    onChanged: (val) => setState(() => _selectedCountry = val)
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: _buildDropdownField<String>(
                        label: 'State/Province', 
                        value: _selectedState, 
                        items: _states.map((s) => DropdownMenuItem(
                          value: s, 
                          child: Text(s, style: TextStyle(color: AppTheme.textPrimary))
                        )).toList(), 
                        onChanged: (val) => setState(() => _selectedState = val)
                      )),
                      const SizedBox(width: 12),
                      Expanded(child: _buildDropdownField<String>(
                        label: 'City', 
                        value: _selectedCity, 
                        items: _cities.map((c) => DropdownMenuItem(
                          value: c, 
                          child: Text(c, style: TextStyle(color: AppTheme.textPrimary))
                        )).toList(), 
                        onChanged: (val) => setState(() => _selectedCity = val)
                      )),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(label: 'Address', controller: _addressController, maxLines: 3),
                ],
              ),
            ),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Container(
        margin: const EdgeInsets.all(20),
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _updateProfile,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentColor,
              foregroundColor: AppTheme.primaryColor,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 0,
            ),
            child: _isLoading 
                ? const SizedBox(
                    height: 24, 
                    width: 24, 
                    child: CircularProgressIndicator(
                      color: AppTheme.primaryColor,
                      strokeWidth: 2,
                    )
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.save, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Update Profile',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
        color: AppTheme.textPrimary,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildProfilePictureUploader() {
    return Center(
      child: Column(
        children: [
          Stack(
            children: [
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppTheme.primaryGradient,
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.accentColor.withValues(alpha: 0.3),
                      blurRadius: 20,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: CircleAvatar(
                  radius: 55,
                  backgroundColor: AppTheme.cardColor,
                  backgroundImage: _pickedImage != null 
                      ? FileImage(File(_pickedImage!.path)) 
                      : (_networkImageUrl != null ? NetworkImage(_networkImageUrl!) : null) as ImageProvider?,
                  child: _pickedImage == null && _networkImageUrl == null 
                      ? Icon(
                          Icons.person,
                          color: AppTheme.textTertiary,
                          size: 48,
                        ) 
                      : null,
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: GestureDetector(
                  onTap: _pickImage,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.accentColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.backgroundColor, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.camera_alt,
                      color: AppTheme.primaryColor,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Tap to change photo',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownField<T>({
    required String label, 
    required T? value, 
    required List<DropdownMenuItem<T>> items, 
    required ValueChanged<T?> onChanged
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<T>(
          value: value,
          items: items,
          onChanged: onChanged,
          dropdownColor: AppTheme.surfaceColor,
          style: TextStyle(color: AppTheme.textPrimary),
          decoration: InputDecoration(
            filled: true,
            fillColor: AppTheme.cardColor,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppTheme.accentColor, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
          validator: (val) => val == null ? 'Please select an option' : null,
        ),
      ],
    );
  }
  
  Widget _buildTextField({
    required String label, 
    required TextEditingController controller, 
    bool isRequired = true, 
    bool enabled = true, 
    TextInputType keyboardType = TextInputType.text, 
    List<TextInputFormatter>? inputFormatters, 
    String? prefixText,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          enabled: enabled,
          maxLines: maxLines,
          style: TextStyle(color: AppTheme.textPrimary),
          decoration: InputDecoration(
            hintText: 'Enter ${label.toLowerCase()}',
            hintStyle: TextStyle(color: AppTheme.textTertiary),
            prefixText: prefixText,
            prefixStyle: TextStyle(color: AppTheme.textPrimary),
            filled: true,
            fillColor: enabled ? AppTheme.cardColor : AppTheme.surfaceColor,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppTheme.accentColor, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
          validator: (value) {
            if (isRequired && (value == null || value.isEmpty)) {
              return 'This field is required';
            }
            return null;
          },
        ),
      ],
    );
  }
}
