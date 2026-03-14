import 'dart:io';
import 'package:elites_chauffeur_partner/models/partner_car.dart';
import 'package:elites_chauffeur_partner/theme/app_theme.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:path/path.dart' as p;

// --- Edit Car Screen Widget ---
class EditCarScreen extends StatefulWidget {
  final PartnerCar car; 

  const EditCarScreen({super.key, required this.car});

  @override
  State<EditCarScreen> createState() => _EditCarScreenState();
}

class _EditCarScreenState extends State<EditCarScreen> {
  final _formKey = GlobalKey<FormState>();

  // --- Controllers for all text fields ---
  late TextEditingController _modelController;
  late TextEditingController _dropOffPriceController;
  late TextEditingController _fullDayPriceController;
  late TextEditingController _descriptionController;
  late TextEditingController _noteController;
  late TextEditingController _seatsController;
  late TextEditingController _fuelController;
  late TextEditingController _securityPriceController;
  late TextEditingController _bodyguardPriceController;

  // --- State variables for all fields ---
  String? _selectedBrand;
  String? _selectedYear;
  String? _selectedExtColor;
  String? _selectedIntColor;
  bool _hasWifi = false;
  bool _hasAirConditioner = false;
  bool _hasRefreshments = false;
  bool _hasBluetooth = false;
  bool _offersSecurity = false;
  bool _offersBodyguards = false;
  bool _isLoading = false;
  int _coverImageIndex = -1;
  List<XFile> _newCarImages = [];
  List<String> _existingImageUrls = [];
  final double _uploadProgress = 0.0;

  @override
  void initState() {
    super.initState();
    // Initialize controllers with default values before loading data
    _modelController = TextEditingController();
    _dropOffPriceController = TextEditingController();
    _fullDayPriceController = TextEditingController();
    _descriptionController = TextEditingController();
    _noteController = TextEditingController();
    _seatsController = TextEditingController();
    _fuelController = TextEditingController();
    _securityPriceController = TextEditingController();
    _bodyguardPriceController = TextEditingController();
    
    // Asynchronously load data from Firestore
    _loadCarData();
  }

  // Fetch full data and pre-fill all form fields
  Future<void> _loadCarData() async {
    final doc = await FirebaseFirestore.instance.collection('cars').doc(widget.car.id).get();
    if (!doc.exists || !mounted) return;

    final data = doc.data() as Map<String, dynamic>;

    // Pre-fill controllers
    _modelController.text = data['model'] ?? '';
    _dropOffPriceController.text = data['priceDropOff']?.toString() ?? '';
    _fullDayPriceController.text = data['priceFullDay']?.toString() ?? '';
    _descriptionController.text = data['about'] ?? '';
    _noteController.text = data['note'] ?? '';
    _seatsController.text = data['details']?['seats']?.toString() ?? '';
    _fuelController.text = data['details']?['fuel'] ?? '';
    _securityPriceController.text = data['extraServices']?['security']?['price']?.toString() ?? '0';
    _bodyguardPriceController.text = data['extraServices']?['bodyguards']?['price']?.toString() ?? '0';

    setState(() {
      _selectedBrand = data['brand'];
      _selectedYear = data['year']?.toString();
      _selectedExtColor = data['exteriorColor'];
      _selectedIntColor = data['interiorColor'];
      _hasWifi = data['benefits']?['wifi'] ?? false;
      _hasAirConditioner = data['benefits']?['ac'] ?? false;
      _hasRefreshments = data['benefits']?['refreshments'] ?? false;
      _hasBluetooth = data['benefits']?['bluetooth'] ?? false;
      _offersSecurity = data['extraServices']?['security']?['offered'] ?? false;
      _offersBodyguards = data['extraServices']?['bodyguards']?['offered'] ?? false;

      // Load existing image URLs
      List<String> urls = List<String>.from(data['imageUrls'] ?? []);
      _existingImageUrls = urls;
      _newCarImages = [];
      _coverImageIndex = urls.indexOf(data['coverImageUrl']);
      if (_coverImageIndex == -1 && urls.isNotEmpty) _coverImageIndex = 0;
    });
  }

  @override
  void dispose() {
    _modelController.dispose();
    _dropOffPriceController.dispose();
    _fullDayPriceController.dispose();
    _descriptionController.dispose();
    _noteController.dispose();
    _seatsController.dispose();
    _fuelController.dispose();
    _securityPriceController.dispose();
    _bodyguardPriceController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final ImagePicker picker = ImagePicker();
    final List<XFile> images = await picker.pickMultiImage(imageQuality: 70);
    if (images.isNotEmpty) {
      setState(() {
        _newCarImages = images.take(10).toList();
        _existingImageUrls.clear();
        _coverImageIndex = _newCarImages.isNotEmpty ? 0 : -1;
      });
    }
  }

  Future<void> _updateCar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      final hostId = FirebaseAuth.instance.currentUser!.uid;
      final storageRef = FirebaseStorage.instance.ref();
      List<String> finalImageUrls = List.from(_existingImageUrls);
      // If new images are picked, upload and replace all
      if (_newCarImages.isNotEmpty) {
        finalImageUrls = [];
        for (int i = 0; i < _newCarImages.length; i++) {
          final imageFile = _newCarImages[i];
          final fileExtension = p.extension(imageFile.path);
          final fileName = '${DateTime.now().millisecondsSinceEpoch}_$i$fileExtension';
          final ref = storageRef.child('cars/$hostId/${widget.car.id}/$fileName');
          await ref.putFile(File(imageFile.path));
          finalImageUrls.add(await ref.getDownloadURL());
        }
      }
      final carData = {
        'brand': _selectedBrand,
        'model': _modelController.text,
        'year': int.tryParse(_selectedYear ?? "0"),
        'exteriorColor': _selectedExtColor,
        'interiorColor': _selectedIntColor,
        'priceDropOff': double.tryParse(_dropOffPriceController.text),
        'priceFullDay': double.tryParse(_fullDayPriceController.text),
        'about': _descriptionController.text,
        'note': _noteController.text,
        'details': {'seats': int.tryParse(_seatsController.text), 'fuel': _fuelController.text},
        'benefits': {'wifi': _hasWifi, 'ac': _hasAirConditioner, 'refreshments': _hasRefreshments, 'bluetooth': _hasBluetooth},
        'extraServices': {
          'security': {'offered': _offersSecurity, 'price': double.tryParse(_securityPriceController.text) ?? 0},
          'bodyguards': {'offered': _offersBodyguards, 'price': double.tryParse(_bodyguardPriceController.text) ?? 0}
        },
        'imageUrls': finalImageUrls,
        'coverImageUrl': _coverImageIndex != -1 && finalImageUrls.isNotEmpty ? finalImageUrls[_coverImageIndex] : (finalImageUrls.isNotEmpty ? finalImageUrls.first : null),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      await FirebaseFirestore.instance.collection('cars').doc(widget.car.id).update(carData);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: AppTheme.textPrimary),
              const SizedBox(width: 12),
              Text('Car updated successfully!'),
            ],
          ),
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
          content: Row(
            children: [
              Icon(Icons.error, color: AppTheme.textPrimary),
              const SizedBox(width: 12),
              Text('Failed to update car: $e'),
            ],
          ),
          backgroundColor: AppTheme.errorColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
  
  final List<String> _brands = ['Acura', 'Alfa Romeo', 'Aston Martin', 'Audi', 'Bentley', 'BMW', 'Bugatti', 'Buick', 'Cadillac', 'Chevrolet', 'Chrysler', 'Dodge', 'Ferrari', 'Ford', 'GMC', 'Genesis', 'Honda', 'Hyundai', 'Infiniti', 'Jaguar', 'Jeep', 'Kia', 'Lamborghini', 'Land Rover', 'Lexus', 'Lincoln', 'Maserati', 'Mazda', 'McLaren', 'Mercedes-Benz', 'Mini', 'Mitsubishi', 'Nissan', 'Polestar', 'Porsche', 'Ram', 'Rivian', 'Rolls Royce', 'Subaru', 'Tesla', 'Toyota', 'Volkswagen', 'Volvo'];
  final List<String> _years = List.generate(20, (index) => (DateTime.now().year - index).toString());
  final List<String> _colors = ['Black', 'White', 'Silver', 'Grey', 'Blue', 'Red', 'Brown', 'Beige', 'Green', 'Gold', 'Yellow', 'Orange', 'Purple', 'Bronze', 'Champagne', 'Cream', 'Tan', 'Charcoal'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundColor,
        elevation: 0,
        leading: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.surfaceColor,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1), 
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: IconButton(
            icon: Icon(
              Icons.close,
              color: AppTheme.textPrimary,
              size: 20,
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        title: Text(
          'Edit Car',
          style: theme.textTheme.titleLarge?.copyWith(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 100.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionCard(
                theme,
                'Update Photos',
                Icons.photo_library,
                _buildMediaUploadGrid(),
              ),
              const SizedBox(height: 24),
              _buildSectionCard(
                theme,
                'Car Details',
                Icons.directions_car,
                Column(
                  children: [
                    _buildDropdownField(
                      label: 'Brand',
                      value: _selectedBrand,
                      items: _brands.map((b) => DropdownMenuItem(value: b, child: Text(b))).toList(),
                      onChanged: (val) => setState(() => _selectedBrand = val),
                    ),
                    _buildTextField(label: 'Model', controller: _modelController),
                    _buildDropdownField(
                      label: 'Year',
                      value: _selectedYear,
                      items: _years.map((y) => DropdownMenuItem(value: y, child: Text(y))).toList(),
                      onChanged: (val) => setState(() => _selectedYear = val),
                    ),
                    _buildDropdownField(
                      label: 'Exterior Color',
                      value: _selectedExtColor,
                      items: _colors.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                      onChanged: (val) => setState(() => _selectedExtColor = val),
                    ),
                    _buildDropdownField(
                      label: 'Interior Color',
                      value: _selectedIntColor,
                      items: _colors.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                      onChanged: (val) => setState(() => _selectedIntColor = val),
                    ),
                    _buildTextField(
                      label: 'Price for Drop-off',
                      controller: _dropOffPriceController,
                      keyboardType: TextInputType.number,
                      prefixText: 'N',
                    ),
                    _buildTextField(
                      label: 'Price for Full Day',
                      controller: _fullDayPriceController,
                      keyboardType: TextInputType.number,
                      prefixText: 'N',
                    ),
                    _buildTextField(
                      label: 'Car Description',
                      controller: _descriptionController,
                      maxLines: 4,
                    ),
                    _buildTextField(
                      label: 'Note (Optional)',
                      controller: _noteController,
                      maxLines: 3,
                      isRequired: false,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _buildSectionCard(
                theme,
                'Car Specifications',
                Icons.settings,
                Row(
                  children: [
                    Expanded(
                      child: _buildTextField(
                        label: 'Seats',
                        controller: _seatsController,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildTextField(
                        label: 'Fuel (e.g., Petrol)',
                        controller: _fuelController,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _buildSectionCard(
                theme,
                'Chauffeur Benefits',
                Icons.star,
                Column(
                  children: [
                    _buildBenefitSwitch(
                      title: 'WI-FI',
                      value: _hasWifi,
                      onChanged: (val) => setState(() => _hasWifi = val),
                    ),
                    _buildBenefitSwitch(
                      title: 'Air Conditioner',
                      value: _hasAirConditioner,
                      onChanged: (val) => setState(() => _hasAirConditioner = val),
                    ),
                    _buildBenefitSwitch(
                      title: 'Refreshments',
                      value: _hasRefreshments,
                      onChanged: (val) => setState(() => _hasRefreshments = val),
                    ),
                    _buildBenefitSwitch(
                      title: 'Bluetooth player',
                      value: _hasBluetooth,
                      onChanged: (val) => setState(() => _hasBluetooth = val),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _buildSectionCard(
                theme,
                'Extra Services',
                Icons.add_circle,
                Column(
                  children: [
                    _buildExtraServiceToggle(
                      theme,
                      'Security Escort',
                      _offersSecurity,
                      _securityPriceController,
                      (val) => setState(() => _offersSecurity = val),
                    ),
                    _buildExtraServiceToggle(
                      theme,
                      'Body Guards',
                      _offersBodyguards,
                      _bodyguardPriceController,
                      (val) => setState(() => _offersBodyguards = val),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16.0),
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _isLoading ? null : _updateCar,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.accentColor,
            foregroundColor: AppTheme.primaryColor,
            padding: const EdgeInsets.symmetric(vertical: 18.0),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16.0),
            ),
            elevation: 8,
            shadowColor: AppTheme.accentColor.withOpacity(0.3),
          ),
          child: _isLoading
              ? SizedBox(
                  height: 24,
                  width: 24,
                  child: CircularProgressIndicator(
                    color: AppTheme.primaryColor,
                    strokeWidth: 2,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.save, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Update Car',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
  
  Widget _buildSectionCard(ThemeData theme, String title, IconData icon, Widget content) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: AppTheme.accentColor,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          content,
        ],
      ),
    );
  }

  Widget _buildMediaUploadGrid() {
    final hasImages = _newCarImages.isNotEmpty || _existingImageUrls.isNotEmpty;
    final images = _newCarImages.isNotEmpty ? _newCarImages : _existingImageUrls;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!hasImages)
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
                    Icon(Icons.add_photo_alternate_outlined, color: AppTheme.textTertiary, size: 40),
                    const SizedBox(height: 8),
                    Text('Add Images', style: Theme.of(context).textTheme.labelMedium?.copyWith(color: AppTheme.textTertiary)),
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
                itemCount: images.length,
                itemBuilder: (context, index) {
                  final isCover = index == _coverImageIndex;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _coverImageIndex = index;
                      });
                    },
                    onLongPress: () {
                      setState(() {
                        if (_newCarImages.isNotEmpty) {
                          _newCarImages.removeAt(index);
                        } else {
                          _existingImageUrls.removeAt(index);
                        }
                        if (_coverImageIndex == index) {
                          _coverImageIndex = (images.length > 1) ? 0 : -1;
                        } else if (_coverImageIndex > index) {
                          _coverImageIndex--;
                        }
                      });
                    },
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: _newCarImages.isNotEmpty
                              ? Image.file(
                                  File((_newCarImages[index]).path),
                                  width: double.infinity,
                                  height: double.infinity,
                                  fit: BoxFit.cover,
                                )
                              : Image.network(
                                  _existingImageUrls[index],
                                  width: double.infinity,
                                  height: double.infinity,
                                  fit: BoxFit.cover,
                                  errorBuilder: (c, e, s) => Container(
                                    color: AppTheme.surfaceColor,
                                    child: Icon(
                                      Icons.broken_image,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                ),
                        ),
                        if (isCover)
                          Positioned(
                            top: 4,
                            right: 4,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppTheme.accentColor,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Cover',
                                style: Theme.of(context).textTheme.labelSmall?.copyWith(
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
                    onPressed: images.length < 10 ? _pickImages : null,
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
                        _newCarImages.clear();
                        _existingImageUrls.clear();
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
                  'Uploading... [38;5;245m${(_uploadProgress * 100).toInt()}%',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: _uploadProgress,
                  backgroundColor: AppTheme.cardColor,
                  valueColor: AlwaysStoppedAnimation<Color>(AppTheme.accentColor),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    String? prefixText,
    bool isRequired = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        style: TextStyle(color: AppTheme.textPrimary),
        decoration: InputDecoration(
          labelText: label,
          prefixText: prefixText,
          filled: true,
          fillColor: AppTheme.surfaceColor,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.0),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.0),
            borderSide: BorderSide(
              color: AppTheme.accentColor,
              width: 2,
            ),
          ),
          labelStyle: TextStyle(color: AppTheme.textSecondary),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
        ),
        validator: (value) =>
            (isRequired && (value == null || value.isEmpty))
                ? 'This field is required'
                : null,
      ),
    );
  }

  Widget _buildDropdownField<T>({
    required String label,
    required T? value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: DropdownButtonFormField<T>(
        value: value,
        items: items,
        onChanged: onChanged,
        dropdownColor: AppTheme.cardColor,
        style: TextStyle(color: AppTheme.textPrimary),
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: AppTheme.surfaceColor,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: AppTheme.accentColor,
              width: 2,
            ),
          ),
          labelStyle: TextStyle(color: AppTheme.textSecondary),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
        ),
        validator: (val) => val == null ? 'Please select an option' : null,
      ),
    );
  }
  
  Widget _buildBenefitSwitch({
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: SwitchListTile(
        title: Text(
          title,
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.w500,
          ),
        ),
        value: value,
        onChanged: onChanged,
        activeColor: AppTheme.accentColor,
        activeTrackColor: AppTheme.accentColor.withValues(alpha: 0.3),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      ),
    );
  }
  
  Widget _buildExtraServiceToggle(
    ThemeData theme,
    String title,
    bool isSelected,
    TextEditingController priceController,
    ValueChanged<bool> onToggle,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          CheckboxListTile(
            title: Text(
              title,
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
            value: isSelected,
            onChanged: (val) => onToggle(val ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: AppTheme.accentColor,
            checkColor: AppTheme.backgroundColor,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          ),
          if (isSelected)
            Padding(
              padding: const EdgeInsets.fromLTRB(40.0, 0.0, 16.0, 16.0),
              child: _buildTextField(
                label: 'Price for $title',
                controller: priceController,
                keyboardType: TextInputType.number,
                prefixText: 'N',
              ),
            )
        ],
      ),
    );
  }
}
