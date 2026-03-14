// ignore_for_file: use_build_context_synchronously, deprecated_member_use

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:path/path.dart' as p;
import 'theme/app_theme.dart';

// --- Add Car Screen Widget ---
class AddCarScreen extends StatefulWidget {
  const AddCarScreen({super.key});

  @override
  State<AddCarScreen> createState() => _AddCarScreenState();
}

class _AddCarScreenState extends State<AddCarScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();

  // Controllers for text fields
  final _modelController = TextEditingController();
  final _licensePlateController = TextEditingController();
  final _mileageController = TextEditingController();
  final _dropOffPriceController = TextEditingController();
  final _fullDayPriceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _noteController = TextEditingController();
  final _seatsController = TextEditingController();
  final _securityPriceController = TextEditingController();
  final _bodyguardPriceController = TextEditingController();
  final _cityController = TextEditingController();
  final _pickupAddressController = TextEditingController();
  final _selfDriveCautionFeeController = TextEditingController();

  // Dropdown values
  String? _selectedBrand;
  String? _selectedYear;
  String? _selectedExtColor;
  String? _selectedVehicleType;
  String? _selectedTransmission;
  String? _selectedFuelType;
  String? _selectedLuggageCapacity;
  String? _selectedDriverOption;

  // Checkbox/Switch values
  bool _hasWifi = false;
  bool _hasAirConditioner = false;
  bool _hasRefreshments = false;
  bool _hasBluetooth = false;
  bool _hasUsbCharging = false;
  bool _hasGpsNavigation = false;
  bool _hasChildSeat = false;
  bool _offersSecurity = false;
  bool _offersBodyguards = false;

  bool _isLoading = false;

  // State variables for handling images
  int _coverImageIndex = -1;
  List<XFile> _carImages = [];
  double _uploadProgress = 0.0;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  // Brand options
  final List<String> _brands = [
    'Mercedes-Benz',
    'BMW',
    'Audi',
    'Porsche',
    'Ferrari',
    'Lamborghini',
    'Bentley',
    'Rolls-Royce',
    'Aston Martin',
    'McLaren',
    'Bugatti',
    'Tesla',
    'Lexus',
    'Jaguar',
    'Range Rover',
    'Maserati',
    'Maybach',
    'Cadillac',
    'Chevrolet',
    'Ford',
    'Honda',
    'Toyota',
    'Nissan',
    'Volkswagen',
    'Mazda',
    'Kia',
    'Dodge',
    'Hyundai',
    'Peugeot',
    'Innoson',
  ];

  final List<String> _years = List.generate(
    25,
    (index) => (2025 - index).toString(),
  );

  final List<String> _colors = [
    'Black',
    'White',
    'Silver',
    'Gray',
    'Red',
    'Blue',
    'Green',
    'Yellow',
    'Orange',
    'Purple',
    'Brown',
    'Gold',
    'Champagne',
  ];

  final List<String> _vehicleTypes = [
    'Sedan',
    'SUV',
    'Coupe',
    'Convertible',
    'Pickup Truck',
    'Van/Minibus',
    'Hatchback',
    'Luxury',
  ];

  final List<String> _transmissions = ['Automatic', 'Manual'];

  final List<String> _fuelTypes = [
    'Petrol',
    'Diesel',
    'Electric',
    'Hybrid',
    'CNG/LPG',
  ];

  final List<String> _luggageCapacities = [
    'Small (1-2 bags)',
    'Medium (3-4 bags)',
    'Large (5+ bags)',
  ];

  final List<String> _driverOptions = [
    'Self-drive only',
    'With driver only',
    'Both options',
  ];

  // Location — Nigeria only (matching onboarding)
  final Map<String, List<String>> _countriesAndStates = {
    'Nigeria': ['Lagos', 'Abuja', 'Port Harcourt'],
  };
  String? _selectedCountry;
  String? _selectedState;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _modelController.dispose();
    _licensePlateController.dispose();
    _mileageController.dispose();
    _dropOffPriceController.dispose();
    _fullDayPriceController.dispose();
    _descriptionController.dispose();
    _noteController.dispose();
    _seatsController.dispose();
    _securityPriceController.dispose();
    _bodyguardPriceController.dispose();
    _cityController.dispose();
    _pickupAddressController.dispose();
    _selfDriveCautionFeeController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final ImagePicker picker = ImagePicker();
    final List<XFile> images = await picker.pickMultiImage(imageQuality: 70);
    if (images.isNotEmpty) {
      setState(() {
        _carImages = images.take(10).toList();
        if (_carImages.isNotEmpty) {
          _coverImageIndex = 0;
        } else {
          _coverImageIndex = -1;
        }
      });
    }
  }

  Future<String> _uploadFile(XFile file, String path) async {
    final storageRef = FirebaseStorage.instance.ref().child(path);
    final uploadTask = storageRef.putFile(File(file.path));

    uploadTask.snapshotEvents.listen((TaskSnapshot snapshot) {
      final progress = snapshot.bytesTransferred / snapshot.totalBytes;
      setState(() {
        _uploadProgress = progress;
      });
    });

    await uploadTask;
    return await storageRef.getDownloadURL();
  }

  Future<void> _postCar() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please fill out all required fields.'),
          backgroundColor: AppTheme.errorColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
      return;
    }
    if (_coverImageIndex == -1) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please select a cover image.'),
          backgroundColor: AppTheme.warningColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _uploadProgress = 0.0;
    });

    try {
      final hostId = FirebaseAuth.instance.currentUser?.uid;
      if (hostId == null) throw Exception('No partner is logged in.');

      final firestore = FirebaseFirestore.instance;

      // Ensure partner data exists in Firestore
      final partnerDoc =
          await firestore.collection('partners').doc(hostId).get();
      if (!partnerDoc.exists) {
        final user = FirebaseAuth.instance.currentUser;
        final displayName = user?.displayName ?? '';
        final nameParts = displayName.split(' ');
        final basicPartnerData = {
          'firstName': nameParts.isNotEmpty ? nameParts.first : 'Partner',
          'lastName': nameParts.length > 1 ? nameParts.last : '',
          'email': user?.email ?? '',
          'accountType': 'individual',
          'companyName': '',
          'country': '',
          'state': '',
          'city': '',
          'phone': '',
          'avatarUrl': user?.photoURL,
          'rating': 0.0,
          'createdAt': FieldValue.serverTimestamp(),
        };
        await firestore
            .collection('partners')
            .doc(hostId)
            .set(basicPartnerData);
      }

      List<String> uploadedImageUrls = [];
      String coverImageUrl = '';

      final List<XFile> imagesToUpload = _carImages;
      if (imagesToUpload.isEmpty) {
        throw Exception('Please upload at least one image.');
      }

      // Upload Images to Firebase Storage
      for (int i = 0; i < imagesToUpload.length; i++) {
        final imageFile = imagesToUpload[i];
        final fileExtension = p.extension(imageFile.path);
        final fileName =
            '${DateTime.now().millisecondsSinceEpoch}_$i$fileExtension';
        final downloadUrl = await _uploadFile(
          imageFile,
          'cars/$hostId/$fileName',
        );
        uploadedImageUrls.add(downloadUrl);

        int originalIndex = _carImages.indexOf(imageFile);
        if (originalIndex == _coverImageIndex) {
          coverImageUrl = downloadUrl;
        }
      }

      if (coverImageUrl.isEmpty) coverImageUrl = uploadedImageUrls[0];

      Map<String, dynamic> carData = {
        'hostId': hostId,
        'brand': _selectedBrand,
        'model': _modelController.text,
        'year': int.tryParse(_selectedYear ?? '0'),
        'vehicleType': _selectedVehicleType,
        'exteriorColor': _selectedExtColor,
        'transmission': _selectedTransmission,
        'licensePlate': _licensePlateController.text.trim(),
        'mileage': int.tryParse(_mileageController.text) ?? 0,
        'priceDropOff': double.tryParse(_dropOffPriceController.text),
        'priceFullDay': double.tryParse(_fullDayPriceController.text),
        'about': _descriptionController.text,
        'note': _noteController.text,
        'details': {
          'seats': int.tryParse(_seatsController.text),
          'fuel': _selectedFuelType,
          'luggageCapacity': _selectedLuggageCapacity,
        },
        'driverOption': _selectedDriverOption,
        'selfDriveCautionFee':
            (_selectedDriverOption == 'Self-drive only' ||
                    _selectedDriverOption == 'Both options')
                ? (double.tryParse(_selfDriveCautionFeeController.text) ?? 0)
                : 0,
        'benefits': {
          'wifi': _hasWifi,
          'ac': _hasAirConditioner,
          'refreshments': _hasRefreshments,
          'bluetooth': _hasBluetooth,
          'usbCharging': _hasUsbCharging,
          'gpsNavigation': _hasGpsNavigation,
          'childSeat': _hasChildSeat,
        },
        'extraServices': {
          'security': {
            'offered': _offersSecurity,
            'price': double.tryParse(_securityPriceController.text) ?? 0,
          },
          'bodyguards': {
            'offered': _offersBodyguards,
            'price': double.tryParse(_bodyguardPriceController.text) ?? 0,
          },
        },
        'imageUrls': uploadedImageUrls,
        'coverImageUrl': coverImageUrl,
        'isAvailable': true,
        'createdAt': FieldValue.serverTimestamp(),
        'country': _selectedCountry,
        'state': _selectedState,
        'city': _cityController.text.trim(),
        'pickupAddress': _pickupAddressController.text.trim(),
      };

      await firestore.collection('cars').add(carData);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Car added successfully!'),
            backgroundColor: AppTheme.successColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppTheme.errorColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _uploadProgress = 0.0;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: FadeTransition(
          opacity: _fadeAnimation,
          child: Text(
            'Add New Car',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        backgroundColor: AppTheme.backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppTheme.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SlideTransition(
        position: _slideAnimation,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                _buildSectionHeader('Car Images', Icons.photo_library),
                const SizedBox(height: 16),
                _buildImagePicker(),
                const SizedBox(height: 32),

                _buildSectionHeader('Basic Information', Icons.info_outline),
                const SizedBox(height: 16),
                _buildBasicInfoSection(),
                const SizedBox(height: 32),

                _buildSectionHeader('Location', Icons.location_on_outlined),
                const SizedBox(height: 16),
                _buildLocationSection(),
                const SizedBox(height: 32),

                _buildSectionHeader('Pricing', Icons.attach_money),
                const SizedBox(height: 16),
                _buildPricingSection(),
                const SizedBox(height: 32),

                _buildSectionHeader('Description', Icons.description),
                const SizedBox(height: 16),
                _buildDescriptionSection(),
                const SizedBox(height: 32),

                _buildSectionHeader('Car Details', Icons.directions_car),
                const SizedBox(height: 16),
                _buildCarDetailsSection(),
                const SizedBox(height: 32),

                _buildSectionHeader('Amenities', Icons.local_offer),
                const SizedBox(height: 16),
                _buildAmenitiesSection(),
                const SizedBox(height: 32),

                _buildSectionHeader('Extra Services', Icons.security),
                const SizedBox(height: 16),
                _buildExtraServicesSection(),
                const SizedBox(height: 40),

                PrimaryButton(
                  text: 'Add Car to Fleet',
                  onPressed: _isLoading ? null : _postCar,
                  isLoading: _isLoading,
                  icon: Icons.add,
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---- Helper Widgets ----

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.accentColor.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: AppTheme.accentColor, size: 20),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  // --- Image Picker (unchanged) ---
  Widget _buildImagePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Upload Car Images',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Add up to 10 images. The first image will be the cover photo.',
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 16),
        if (_carImages.isEmpty)
          GestureDetector(
            onTap: _pickImages,
            child: Container(
              height: 120,
              width: 120,
              decoration: BoxDecoration(
                color: AppTheme.cardColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.accentColor, width: 2),
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.add_photo_alternate_outlined,
                      color: AppTheme.textTertiary,
                      size: 40,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Add Images',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AppTheme.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          Column(
            children: [
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1,
                ),
                itemCount: _carImages.length,
                itemBuilder: (context, index) {
                  final image = _carImages[index];
                  final isCover = index == _coverImageIndex;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _coverImageIndex = index;
                      });
                    },
                    onLongPress: () {
                      setState(() {
                        _carImages.removeAt(index);
                        if (_coverImageIndex == index) {
                          _coverImageIndex = _carImages.isNotEmpty ? 0 : -1;
                        } else if (_coverImageIndex > index) {
                          _coverImageIndex--;
                        }
                      });
                    },
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            File(image.path),
                            width: double.infinity,
                            height: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                        if (isCover)
                          Positioned(
                            top: 4,
                            right: 4,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.accentColor,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Cover',
                                style: Theme.of(
                                  context,
                                ).textTheme.labelSmall?.copyWith(
                                  color: AppTheme.primaryColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  ElevatedButton.icon(
                    onPressed: _carImages.length < 10 ? _pickImages : null,
                    icon: const Icon(Icons.add),
                    label: const Text('Add More'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.accentColor,
                      foregroundColor: AppTheme.primaryColor,
                    ),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton.icon(
                    onPressed: () {
                      setState(() {
                        _carImages.clear();
                        _coverImageIndex = -1;
                      });
                    },
                    icon: const Icon(Icons.delete),
                    label: const Text('Remove All'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.errorColor,
                      foregroundColor: AppTheme.primaryColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
        if (_uploadProgress > 0 && _uploadProgress < 1)
          Container(
            margin: const EdgeInsets.only(top: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Uploading... ${(_uploadProgress * 100).toInt()}%',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: _uploadProgress,
                  backgroundColor: AppTheme.cardColor,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    AppTheme.accentColor,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // --- Basic Info Section ---
  Widget _buildBasicInfoSection() {
    return Column(
      children: [
        // Brand dropdown
        _buildStyledDropdown(
          label: 'Brand *',
          hint: 'Select car brand',
          value: _selectedBrand,
          items: _brands,
          onChanged: (val) => setState(() => _selectedBrand = val),
          validator: (val) => val == null ? 'Please select a brand' : null,
        ),
        const SizedBox(height: 16),

        // Model field
        CustomTextField(
          label: 'Model *',
          hint: 'e.g. Camry, X5, C-Class',
          controller: _modelController,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please enter the car model';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),

        // Year and Vehicle Type row
        Row(
          children: [
            Expanded(
              child: _buildStyledDropdown(
                label: 'Year *',
                hint: 'Year',
                value: _selectedYear,
                items: _years,
                onChanged: (val) => setState(() => _selectedYear = val),
                validator: (val) => val == null ? 'Required' : null,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildStyledDropdown(
                label: 'Vehicle Type *',
                hint: 'Type',
                value: _selectedVehicleType,
                items: _vehicleTypes,
                onChanged: (val) => setState(() => _selectedVehicleType = val),
                validator: (val) => val == null ? 'Required' : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Exterior Color and Transmission row
        Row(
          children: [
            Expanded(
              child: _buildStyledDropdown(
                label: 'Exterior Color',
                hint: 'Color',
                value: _selectedExtColor,
                items: _colors,
                onChanged: (val) => setState(() => _selectedExtColor = val),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildStyledDropdown(
                label: 'Transmission *',
                hint: 'Select',
                value: _selectedTransmission,
                items: _transmissions,
                onChanged: (val) => setState(() => _selectedTransmission = val),
                validator: (val) => val == null ? 'Required' : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // License Plate
        CustomTextField(
          label: 'License Plate Number *',
          hint: 'e.g. LAG-123-AB',
          controller: _licensePlateController,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'License plate is required';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),

        // Mileage
        CustomTextField(
          label: 'Mileage (km)',
          hint: 'e.g. 35000',
          controller: _mileageController,
          keyboardType: TextInputType.number,
        ),
      ],
    );
  }

  // --- Location Section (Nigeria only) ---
  Widget _buildLocationSection() {
    return Column(
      children: [
        _buildStyledDropdown(
          label: 'Country *',
          hint: 'Select country',
          value: _selectedCountry,
          items: _countriesAndStates.keys.toList(),
          onChanged: (val) {
            setState(() {
              _selectedCountry = val;
              _selectedState = null;
            });
          },
          validator: (val) => val == null ? 'Please select a country' : null,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildStyledDropdown(
                label: 'State *',
                hint: 'Select state',
                value: _selectedState,
                items:
                    _selectedCountry != null
                        ? (_countriesAndStates[_selectedCountry] ?? [])
                        : [],
                onChanged:
                    _selectedCountry != null
                        ? (val) => setState(() => _selectedState = val)
                        : null,
                validator:
                    (val) => val == null ? 'Please select a state' : null,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: CustomTextField(
                label: 'City *',
                hint: 'e.g. Ikeja',
                controller: _cityController,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'City is required';
                  }
                  return null;
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        CustomTextField(
          label: 'Pickup Address',
          hint: 'Where renters pick up the car',
          controller: _pickupAddressController,
          maxLines: 2,
        ),
      ],
    );
  }

  // --- Pricing Section ---
  Widget _buildPricingSection() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: CustomTextField(
                label: 'Drop-off Price (₦) *',
                hint: '0.00',
                controller: _dropOffPriceController,
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter drop-off price';
                  }
                  if (double.tryParse(value) == null) {
                    return 'Please enter a valid price';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: CustomTextField(
                label: 'Full Day Price (₦) *',
                hint: '0.00',
                controller: _fullDayPriceController,
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter full day price';
                  }
                  if (double.tryParse(value) == null) {
                    return 'Please enter a valid price';
                  }
                  return null;
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  // --- Description Section ---
  Widget _buildDescriptionSection() {
    return Column(
      children: [
        CustomTextField(
          label: 'About the Car',
          hint: 'Describe your car and its features...',
          controller: _descriptionController,
          maxLines: 4,
        ),
        const SizedBox(height: 16),
        CustomTextField(
          label: 'Additional Notes',
          hint: 'Any special notes for clients...',
          controller: _noteController,
          maxLines: 3,
        ),
      ],
    );
  }

  // --- Car Details Section ---
  Widget _buildCarDetailsSection() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: CustomTextField(
                label: 'Number of Seats',
                hint: '4',
                controller: _seatsController,
                keyboardType: TextInputType.number,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildStyledDropdown(
                label: 'Fuel Type *',
                hint: 'Fuel',
                value: _selectedFuelType,
                items: _fuelTypes,
                onChanged: (val) => setState(() => _selectedFuelType = val),
                validator: (val) => val == null ? 'Required' : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildStyledDropdown(
                label: 'Luggage Capacity',
                hint: 'Select',
                value: _selectedLuggageCapacity,
                items: _luggageCapacities,
                onChanged:
                    (val) => setState(() => _selectedLuggageCapacity = val),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildStyledDropdown(
                label: 'Driver Option *',
                hint: 'Select',
                value: _selectedDriverOption,
                items: _driverOptions,
                onChanged: (val) => setState(() => _selectedDriverOption = val),
                validator: (val) => val == null ? 'Required' : null,
              ),
            ),
          ],
        ),
        // Conditional: Self-Drive Caution Fee
        if (_selectedDriverOption == 'Self-drive only' ||
            _selectedDriverOption == 'Both options') ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.accentColor.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.accentColor.withOpacity(0.25)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: AppTheme.accentColor,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'A caution fee is a refundable security deposit held '
                    'when renters drive your car themselves. It protects '
                    'you against potential damage, traffic fines, or '
                    'unpaid charges. The full amount is returned when '
                    'the car comes back in good condition.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          CustomTextField(
            label: 'Self-Drive Caution Fee (₦) *',
            hint: 'e.g. 50000',
            controller: _selfDriveCautionFeeController,
            keyboardType: TextInputType.number,
            validator: (value) {
              if (_selectedDriverOption == 'Self-drive only' ||
                  _selectedDriverOption == 'Both options') {
                if (value == null || value.isEmpty) {
                  return 'Please enter a caution fee amount';
                }
                if (double.tryParse(value) == null) {
                  return 'Please enter a valid amount';
                }
              }
              return null;
            },
          ),
        ],
      ],
    );
  }

  // --- Amenities Section ---
  Widget _buildAmenitiesSection() {
    return Column(
      children: [
        _buildCheckboxTile('WiFi Available', _hasWifi, (value) {
          setState(() => _hasWifi = value!);
        }),
        _buildCheckboxTile('Air Conditioning', _hasAirConditioner, (value) {
          setState(() => _hasAirConditioner = value!);
        }),
        _buildCheckboxTile('Refreshments', _hasRefreshments, (value) {
          setState(() => _hasRefreshments = value!);
        }),
        _buildCheckboxTile('Bluetooth Audio', _hasBluetooth, (value) {
          setState(() => _hasBluetooth = value!);
        }),
        _buildCheckboxTile('USB Charging', _hasUsbCharging, (value) {
          setState(() => _hasUsbCharging = value!);
        }),
        _buildCheckboxTile('GPS / Navigation', _hasGpsNavigation, (value) {
          setState(() => _hasGpsNavigation = value!);
        }),
        _buildCheckboxTile('Child Seat Available', _hasChildSeat, (value) {
          setState(() => _hasChildSeat = value!);
        }),
      ],
    );
  }

  Widget _buildCheckboxTile(
    String title,
    bool value,
    ValueChanged<bool?> onChanged,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: CheckboxListTile(
        title: Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppTheme.textPrimary),
        ),
        value: value,
        onChanged: onChanged,
        activeColor: AppTheme.accentColor,
        checkColor: AppTheme.primaryColor,
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
      ),
    );
  }

  // --- Extra Services Section ---
  Widget _buildExtraServicesSection() {
    return Column(
      children: [
        _buildCheckboxTile('Security Service', _offersSecurity, (value) {
          setState(() => _offersSecurity = value!);
        }),
        if (_offersSecurity) ...[
          const SizedBox(height: 8),
          CustomTextField(
            label: 'Security Service Price (₦)',
            hint: '0.00',
            controller: _securityPriceController,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 16),
        ],

        _buildCheckboxTile('Bodyguard Service', _offersBodyguards, (value) {
          setState(() => _offersBodyguards = value!);
        }),
        if (_offersBodyguards) ...[
          const SizedBox(height: 8),
          CustomTextField(
            label: 'Bodyguard Service Price (₦)',
            hint: '0.00',
            controller: _bodyguardPriceController,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }

  // --- Reusable Styled Dropdown ---
  Widget _buildStyledDropdown({
    required String label,
    required String hint,
    required String? value,
    required List<String> items,
    required void Function(String?)? onChanged,
    String? Function(String?)? validator,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppTheme.textTertiary.withOpacity(0.3)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppTheme.textTertiary.withOpacity(0.3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppTheme.accentColor),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppTheme.errorColor),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppTheme.errorColor),
        ),
        filled: true,
        fillColor: AppTheme.cardColor,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),
      items:
          items.map((item) {
            return DropdownMenuItem<String>(
              value: item,
              child: Text(
                item,
                style: TextStyle(
                  color:
                      value == item
                          ? AppTheme.accentColor
                          : AppTheme.textPrimary,
                ),
              ),
            );
          }).toList(),
      onChanged: onChanged,
      validator: validator,
      icon: Icon(Icons.keyboard_arrow_down, color: AppTheme.textTertiary),
      dropdownColor: AppTheme.surfaceColor,
      style: TextStyle(color: AppTheme.textPrimary, fontSize: 16),
      isExpanded: true,
    );
  }
}
