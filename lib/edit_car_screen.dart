import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:path/path.dart' as p;

import 'theme/app_theme.dart';
import 'theme/app_widgets.dart';
import 'models/partner_car.dart';

class EditCarScreen extends StatefulWidget {
  final PartnerCar car;

  const EditCarScreen({super.key, required this.car});

  @override
  State<EditCarScreen> createState() => _EditCarScreenState();
}

class _EditCarScreenState extends State<EditCarScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  late TextEditingController _modelController;
  late TextEditingController _licensePlateController;
  late TextEditingController _mileageController;
  late TextEditingController _dropOffPriceController;
  late TextEditingController _fullDayPriceController;
  late TextEditingController _descriptionController;
  late TextEditingController _noteController;
  late TextEditingController _seatsController;
  late TextEditingController _securityPriceController;
  late TextEditingController _bodyguardPriceController;
  late TextEditingController _cityController;
  late TextEditingController _pickupAddressController;
  late TextEditingController _selfDriveCautionFeeController;

  // State
  String? _selectedBrand;
  String? _selectedYear;
  String? _selectedExtColor;
  String? _selectedIntColor;
  String? _selectedVehicleType;
  String? _selectedTransmission;
  String? _selectedFuelType;
  String? _selectedLuggageCapacity;
  String? _selectedDriverOption;
  String? _selectedCountry;
  String? _selectedState;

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
  int _coverImageIndex = -1;
  List<XFile> _newImages = [];
  List<String> _existingUrls = [];

  // Options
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
  final List<String> _countries = ['Nigeria'];
  final Map<String, List<String>> _statesByCountry = {
    'Nigeria': ['Lagos', 'Abuja', 'Port Harcourt', 'Other'],
  };

  @override
  void initState() {
    super.initState();
    _modelController = TextEditingController();
    _licensePlateController = TextEditingController();
    _mileageController = TextEditingController();
    _dropOffPriceController = TextEditingController();
    _fullDayPriceController = TextEditingController();
    _descriptionController = TextEditingController();
    _noteController = TextEditingController();
    _seatsController = TextEditingController();
    _securityPriceController = TextEditingController();
    _bodyguardPriceController = TextEditingController();
    _cityController = TextEditingController();
    _pickupAddressController = TextEditingController();
    _selfDriveCautionFeeController = TextEditingController();

    _loadCarData();
  }

  Future<void> _loadCarData() async {
    setState(() => _isLoading = true);
    try {
      final doc =
          await FirebaseFirestore.instance
              .collection('cars')
              .doc(widget.car.id)
              .get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        _modelController.text = data['model'] ?? '';
        _licensePlateController.text = data['licensePlate'] ?? '';
        _mileageController.text = data['mileage']?.toString() ?? '';
        _dropOffPriceController.text = data['priceDropOff']?.toString() ?? '';
        _fullDayPriceController.text = data['priceFullDay']?.toString() ?? '';
        _descriptionController.text = data['about'] ?? '';
        _noteController.text = data['note'] ?? '';
        _cityController.text = data['city'] ?? '';
        _pickupAddressController.text = data['pickupAddress'] ?? '';
        _selfDriveCautionFeeController.text =
            data['selfDriveCautionFee']?.toString() ?? '';

        final details = data['details'] ?? {};
        _seatsController.text = details['seats']?.toString() ?? '';
        _selectedFuelType = details['fuel'];
        _selectedLuggageCapacity = details['luggageCapacity'];

        final extra = data['extraServices'] ?? {};
        _offersSecurity = extra['security']?['offered'] ?? false;
        _securityPriceController.text =
            extra['security']?['price']?.toString() ?? '';
        _offersBodyguards = extra['bodyguards']?['offered'] ?? false;
        _bodyguardPriceController.text =
            extra['bodyguards']?['price']?.toString() ?? '';

        final benefits = data['benefits'] ?? {};
        _hasWifi = benefits['wifi'] ?? false;
        _hasAirConditioner = benefits['ac'] ?? false;
        _hasRefreshments = benefits['refreshments'] ?? false;
        _hasBluetooth = benefits['bluetooth'] ?? false;
        _hasUsbCharging = benefits['usbCharging'] ?? false;
        _hasGpsNavigation = benefits['gpsNavigation'] ?? false;
        _hasChildSeat = benefits['childSeat'] ?? false;

        setState(() {
          _selectedBrand = data['brand'];
          _selectedYear = data['year']?.toString();
          _selectedVehicleType = data['vehicleType'];
          _selectedExtColor = data['exteriorColor'];
          _selectedIntColor = data['interiorColor'];
          _selectedTransmission = data['transmission'];
          _selectedDriverOption = data['driverOption'];
          _selectedCountry = data['country'] ?? 'Nigeria';
          _selectedState = data['state'];
          _existingUrls = List<String>.from(data['imageUrls'] ?? []);
          final coverUrl = data['coverImageUrl'];
          if (coverUrl != null) {
            _coverImageIndex = _existingUrls.indexOf(coverUrl);
          }
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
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
    super.dispose();
  }

  Future<void> _pickImages() async {
    final picker = ImagePicker();
    final images = await picker.pickMultiImage(imageQuality: 70);
    if (images.isNotEmpty) {
      setState(() {
        _newImages = images.take(10).toList();
        _existingUrls = [];
        _coverImageIndex = 0;
      });
    }
  }

  Future<void> _updateCar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final hostId = FirebaseAuth.instance.currentUser?.uid;
      List<String> finalUrls = List.from(_existingUrls);

      if (_newImages.isNotEmpty) {
        finalUrls = [];
        for (int i = 0; i < _newImages.length; i++) {
          final file = File(_newImages[i].path);
          final fileName =
              '${DateTime.now().millisecondsSinceEpoch}_$i${p.extension(_newImages[i].path)}';
          final ref = FirebaseStorage.instance.ref().child(
            'cars/$hostId/$fileName',
          );
          await ref.putFile(file);
          finalUrls.add(await ref.getDownloadURL());
        }
      }

      final carData = {
        'brand': _selectedBrand,
        'model': _modelController.text.trim(),
        'year': int.tryParse(_selectedYear ?? '0'),
        'vehicleType': _selectedVehicleType,
        'exteriorColor': _selectedExtColor,
        'interiorColor': _selectedIntColor,
        'transmission': _selectedTransmission,
        'licensePlate': _licensePlateController.text.trim(),
        'mileage': _mileageController.text.trim(),
        'priceDropOff': double.tryParse(_dropOffPriceController.text),
        'priceFullDay': double.tryParse(_fullDayPriceController.text),
        'about': _descriptionController.text.trim(),
        'note': _noteController.text.trim(),
        'city': _cityController.text.trim(),
        'state': _selectedState,
        'country': _selectedCountry,
        'pickupAddress': _pickupAddressController.text.trim(),
        'driverOption': _selectedDriverOption,
        'selfDriveCautionFee':
            double.tryParse(_selfDriveCautionFeeController.text) ?? 0,
        'details': {
          'seats': int.tryParse(_seatsController.text),
          'fuel': _selectedFuelType,
          'luggageCapacity': _selectedLuggageCapacity,
        },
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
        'imageUrls': finalUrls,
        'coverImageUrl':
            _coverImageIndex != -1 && finalUrls.isNotEmpty
                ? finalUrls[_coverImageIndex]
                : (finalUrls.isNotEmpty ? finalUrls[0] : null),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await FirebaseFirestore.instance
          .collection('cars')
          .doc(widget.car.id)
          .update(carData);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error updating vehicle: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.backgroundColor,
      appBar: AppBar(
        title: Text('Edit Vehicle', style: context.textTheme.headlineSmall),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body:
          _isLoading && _selectedBrand == null
              ? const Center(child: AppLoadingIndicator())
              : SafeArea(
                child: SingleChildScrollView(
                  padding: AppResponsive.screenPadding(
                    context,
                  ).add(EdgeInsets.only(bottom: 100.h)),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        _buildSection(
                          'Vehicle Photos',
                          Icons.photo_library_outlined,
                          _buildImageGrid(),
                        ),
                        SizedBox(height: AppSpacing.lg),
                        _buildSection(
                          'Basic Information',
                          Icons.info_outline,
                          _buildBasicInfo(),
                        ),
                        SizedBox(height: AppSpacing.lg),
                        _buildSection(
                          'Specifications',
                          Icons.settings_outlined,
                          _buildSpecs(),
                        ),
                        SizedBox(height: AppSpacing.lg),
                        _buildSection(
                          'Premium Amenities',
                          Icons.star_outline,
                          _buildAmenities(),
                        ),
                        SizedBox(height: AppSpacing.lg),
                        _buildSection(
                          'Pickup Location',
                          Icons.location_on_outlined,
                          _buildLocation(),
                        ),
                        SizedBox(height: AppSpacing.lg),
                        _buildSection(
                          'Extra Services',
                          Icons.security_outlined,
                          _buildExtraServices(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: AppButton.primary(
          text: 'UPDATE VEHICLE',
          onPressed: _isLoading ? null : _updateCar,
          isLoading: _isLoading,
        ),
      ),
    );
  }

  Widget _buildSection(String title, IconData icon, Widget content) {
    return AppCard.elevated(
      padding: EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary, size: AppIconSize.sm),
              SizedBox(width: AppSpacing.sm),
              Text(title, style: context.textTheme.titleLarge),
            ],
          ),
          SizedBox(height: AppSpacing.lg),
          content,
        ],
      ),
    );
  }

  Widget _buildImageGrid() {
    final images = _newImages.isNotEmpty ? _newImages : _existingUrls;
    return Column(
      children: [
        if (images.isEmpty)
          AppCard(
            variant: AppCardVariant.outlined,
            onTap: _pickImages,
            height: 120.h,
            width: double.infinity,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.add_a_photo_outlined, color: context.textSecondary),
                SizedBox(height: AppSpacing.xs),
                Text('Add Photos', style: context.textTheme.bodySmall),
              ],
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: AppSpacing.sm,
              mainAxisSpacing: AppSpacing.sm,
              childAspectRatio: 1,
            ),
            itemCount: images.length,
            itemBuilder: (context, index) {
              final isCover = index == _coverImageIndex;
              return GestureDetector(
                onTap: () => setState(() => _coverImageIndex = index),
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius: AppRadius.smAll,
                      child:
                          _newImages.isNotEmpty
                              ? Image.file(
                                File((images[index] as XFile).path),
                                fit: BoxFit.cover,
                                width: double.infinity,
                                height: double.infinity,
                              )
                              : Image.network(
                                images[index] as String,
                                fit: BoxFit.cover,
                                width: double.infinity,
                                height: double.infinity,
                              ),
                    ),
                    if (isCover)
                      Positioned(
                        top: 4,
                        right: 4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'COVER',
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _buildBasicInfo() {
    return Column(
      children: [
        _buildStyledDropdown(
          label: 'Brand',
          value: _selectedBrand,
          items: _brands,
          onChanged: (v) => setState(() => _selectedBrand = v),
        ),
        SizedBox(height: AppSpacing.md),
        AppTextField(
          label: 'Model Name',
          controller: _modelController,
          hint: 'e.g. S-Class',
        ),
        SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: _buildStyledDropdown(
                label: 'Year',
                value: _selectedYear,
                items: _years,
                onChanged: (v) => setState(() => _selectedYear = v),
              ),
            ),
            SizedBox(width: AppSpacing.md),
            Expanded(
              child: _buildStyledDropdown(
                label: 'Type',
                value: _selectedVehicleType,
                items: _vehicleTypes,
                onChanged: (v) => setState(() => _selectedVehicleType = v),
              ),
            ),
          ],
        ),
        SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: _buildStyledDropdown(
                label: 'Ext. Color',
                value: _selectedExtColor,
                items: _colors,
                onChanged: (v) => setState(() => _selectedExtColor = v),
              ),
            ),
            SizedBox(width: AppSpacing.md),
            Expanded(
              child: _buildStyledDropdown(
                label: 'Int. Color',
                value: _selectedIntColor,
                items: _colors,
                onChanged: (v) => setState(() => _selectedIntColor = v),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSpecs() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: AppTextField(
                label: 'Seats',
                controller: _seatsController,
                keyboardType: TextInputType.number,
              ),
            ),
            SizedBox(width: AppSpacing.md),
            Expanded(
              child: _buildStyledDropdown(
                label: 'Transmission',
                value: _selectedTransmission,
                items: _transmissions,
                onChanged: (v) => setState(() => _selectedTransmission = v),
              ),
            ),
          ],
        ),
        SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: _buildStyledDropdown(
                label: 'Fuel Type',
                value: _selectedFuelType,
                items: _fuelTypes,
                onChanged: (v) => setState(() => _selectedFuelType = v),
              ),
            ),
            SizedBox(width: AppSpacing.md),
            Expanded(
              child: _buildStyledDropdown(
                label: 'Luggage',
                value: _selectedLuggageCapacity,
                items: _luggageCapacities,
                onChanged: (v) => setState(() => _selectedLuggageCapacity = v),
              ),
            ),
          ],
        ),
        SizedBox(height: AppSpacing.md),
        AppTextField(
          label: 'License Plate',
          controller: _licensePlateController,
          hint: 'e.g. ABC-123DE',
        ),
        SizedBox(height: AppSpacing.md),
        AppTextField(
          label: 'Mileage (km)',
          controller: _mileageController,
          keyboardType: TextInputType.number,
        ),
        SizedBox(height: AppSpacing.md),
        _buildStyledDropdown(
          label: 'Driver Option',
          value: _selectedDriverOption,
          items: _driverOptions,
          onChanged: (v) => setState(() => _selectedDriverOption = v),
        ),
        if (_selectedDriverOption == 'Self-drive only' ||
            _selectedDriverOption == 'Both options') ...[
          SizedBox(height: AppSpacing.md),
          AppTextField(
            label: 'Caution Fee (₦)',
            controller: _selfDriveCautionFeeController,
            keyboardType: TextInputType.number,
            hint: '50000',
          ),
        ],
        SizedBox(height: AppSpacing.md),
        AppTextField(
          label: 'Daily Price (₦)',
          controller: _fullDayPriceController,
          keyboardType: TextInputType.number,
          hint: 'e.g. 15000',
        ),
        SizedBox(height: AppSpacing.md),
        AppTextField(
          label: 'About Vehicle',
          controller: _descriptionController,
          maxLines: 4,
          hint: 'Describe the vehicle condition and features...',
        ),
      ],
    );
  }

  Widget _buildAmenities() {
    return Column(
      children: [
        _buildPremiumSwitch(
          'Onboard WiFi',
          _hasWifi,
          (v) => setState(() => _hasWifi = v),
        ),
        _buildPremiumSwitch(
          'Climate Control (AC)',
          _hasAirConditioner,
          (v) => setState(() => _hasAirConditioner = v),
        ),
        _buildPremiumSwitch(
          'Refreshments',
          _hasRefreshments,
          (v) => setState(() => _hasRefreshments = v),
        ),
        _buildPremiumSwitch(
          'Bluetooth Audio',
          _hasBluetooth,
          (v) => setState(() => _hasBluetooth = v),
        ),
        _buildPremiumSwitch(
          'USB Charging',
          _hasUsbCharging,
          (v) => setState(() => _hasUsbCharging = v),
        ),
        _buildPremiumSwitch(
          'GPS Navigation',
          _hasGpsNavigation,
          (v) => setState(() => _hasGpsNavigation = v),
        ),
        _buildPremiumSwitch(
          'Child Seat',
          _hasChildSeat,
          (v) => setState(() => _hasChildSeat = v),
        ),
      ],
    );
  }

  Widget _buildLocation() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildStyledDropdown(
                label: 'Country',
                value: _selectedCountry,
                items: _countries,
                onChanged:
                    (v) => setState(() {
                      _selectedCountry = v;
                      _selectedState = null;
                    }),
              ),
            ),
            SizedBox(width: AppSpacing.md),
            Expanded(
              child: _buildStyledDropdown(
                label: 'State',
                value: _selectedState,
                items:
                    _selectedCountry != null
                        ? _statesByCountry[_selectedCountry]!
                        : [],
                onChanged: (v) => setState(() => _selectedState = v),
              ),
            ),
          ],
        ),
        SizedBox(height: AppSpacing.md),
        AppTextField(label: 'City', controller: _cityController),
        SizedBox(height: AppSpacing.md),
        AppTextField(
          label: 'Pickup Address',
          controller: _pickupAddressController,
          maxLines: 2,
        ),
      ],
    );
  }

  Widget _buildExtraServices() {
    return Column(
      children: [
        _buildExtraServiceToggle(
          'Security Escort',
          _offersSecurity,
          _securityPriceController,
          (v) => setState(() => _offersSecurity = v),
        ),
        SizedBox(height: AppSpacing.md),
        _buildExtraServiceServiceToggle(
          'Body Guards',
          _offersBodyguards,
          _bodyguardPriceController,
          (v) => setState(() => _offersBodyguards = v),
        ),
      ],
    );
  }

  // Helper Widgets
  Widget _buildPremiumSwitch(
    String label,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return SwitchListTile(
      title: Text(label, style: context.textTheme.bodyMedium),
      value: value,
      onChanged: (v) {
        HapticFeedback.lightImpact();
        onChanged(v);
      },
      activeColor: AppColors.primary,
      contentPadding: EdgeInsets.zero,
    );
  }

  Widget _buildExtraServiceToggle(
    String label,
    bool isSelected,
    TextEditingController ctrl,
    ValueChanged<bool> onToggle,
  ) {
    return Column(
      children: [
        CheckboxListTile(
          title: Text(label, style: context.textTheme.bodyMedium),
          value: isSelected,
          onChanged: (v) {
            HapticFeedback.lightImpact();
            onToggle(v ?? false);
          },
          activeColor: AppColors.primary,
          checkColor: Colors.black,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
        ),
        if (isSelected)
          Padding(
            padding: EdgeInsets.only(left: AppSpacing.xl, top: AppSpacing.xs),
            child: AppTextField(
              label: '$label Price (₦)',
              controller: ctrl,
              keyboardType: TextInputType.number,
            ),
          ),
      ],
    );
  }

  // Small fix for bodyguards naming consistency
  Widget _buildExtraServiceServiceToggle(
    String label,
    bool isSelected,
    TextEditingController ctrl,
    ValueChanged<bool> onToggle,
  ) {
    return _buildExtraServiceToggle(label, isSelected, ctrl, onToggle);
  }

  Widget _buildStyledDropdown({
    required String label,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      items:
          items
              .map(
                (e) => DropdownMenuItem(
                  value: e,
                  child: Text(e, style: context.textTheme.bodyMedium),
                ),
              )
              .toList(),
      onChanged: onChanged,
      dropdownColor: context.cardColor,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor:
            context.isDark ? AppColors.darkCard : AppColors.lightSurfaceVariant,
        border: OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide.none,
        ),
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
      ),
    );
  }
}
