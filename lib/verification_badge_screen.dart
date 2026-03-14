import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class VerificationBadgeScreen extends StatefulWidget {
  const VerificationBadgeScreen({super.key});

  @override
  State<VerificationBadgeScreen> createState() => _VerificationBadgeScreenState();
}

class _VerificationBadgeScreenState extends State<VerificationBadgeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _addressController = TextEditingController();
  final _idNumberController = TextEditingController();
  String? _selectedIdType;
  XFile? _idImage;
  bool _isSubmitting = false;
  String _status = 'none'; // none, pending, approved, rejected

  final List<String> _idTypes = [
    'National ID',
    'Driver\'s License',
    'International Passport',
    'Voter\'s Card',
  ];

  @override
  void dispose() {
    _fullNameController.dispose();
    _addressController.dispose();
    _idNumberController.dispose();
    super.dispose();
  }

  Future<void> _pickIdImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() => _idImage = picked);
    }
  }

  Future<void> _submitVerification() async {
    if (!_formKey.currentState!.validate() || _idImage == null) return;
    setState(() => _isSubmitting = true);
    // Simulate backend submission and approval
    await Future.delayed(const Duration(seconds: 2));
    setState(() {
      _isSubmitting = false;
      _status = 'pending';
    });
    // Simulate admin approval after 3 seconds
    await Future.delayed(const Duration(seconds: 3));
    setState(() {
      _status = 'approved';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Verification Badge'),
        backgroundColor: Colors.black,
      ),
      backgroundColor: Colors.black,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: _status == 'approved'
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.verified, color: Color(0xFFFFD700), size: 80),
                    const SizedBox(height: 24),
                    const Text(
                      'You are now a verified ElitePro Partner!',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'A gold verification badge will now appear beside your name.',
                      style: TextStyle(color: Colors.white70, fontSize: 16),
                      textAlign: TextAlign.center,
                    ),
                  ],
                )
              : Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Fill in your details and upload a valid ID for verification.',
                        style: TextStyle(color: Colors.white70, fontSize: 16),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      TextFormField(
                        controller: _fullNameController,
                        decoration: const InputDecoration(
                          labelText: 'Full Name',
                          labelStyle: TextStyle(color: Colors.white70),
                          border: OutlineInputBorder(),
                          enabledBorder: OutlineInputBorder(
                            borderSide: BorderSide(color: Colors.white30),
                          ),
                        ),
                        style: const TextStyle(color: Colors.white),
                        validator: (v) => v == null || v.isEmpty ? 'Enter your full name' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _addressController,
                        decoration: const InputDecoration(
                          labelText: 'Address',
                          labelStyle: TextStyle(color: Colors.white70),
                          border: OutlineInputBorder(),
                          enabledBorder: OutlineInputBorder(
                            borderSide: BorderSide(color: Colors.white30),
                          ),
                        ),
                        style: const TextStyle(color: Colors.white),
                        validator: (v) => v == null || v.isEmpty ? 'Enter your address' : null,
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        value: _selectedIdType,
                        items: _idTypes
                            .map((type) => DropdownMenuItem(
                                  value: type,
                                  child: Text(type, style: const TextStyle(color: Colors.black)),
                                ))
                            .toList(),
                        onChanged: (v) => setState(() => _selectedIdType = v),
                        decoration: const InputDecoration(
                          labelText: 'ID Type',
                          labelStyle: TextStyle(color: Colors.white70),
                          border: OutlineInputBorder(),
                          enabledBorder: OutlineInputBorder(
                            borderSide: BorderSide(color: Colors.white30),
                          ),
                        ),
                        dropdownColor: Colors.white,
                        validator: (v) => v == null ? 'Select ID type' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _idNumberController,
                        decoration: const InputDecoration(
                          labelText: 'ID Number',
                          labelStyle: TextStyle(color: Colors.white70),
                          border: OutlineInputBorder(),
                          enabledBorder: OutlineInputBorder(
                            borderSide: BorderSide(color: Colors.white30),
                          ),
                        ),
                        style: const TextStyle(color: Colors.white),
                        validator: (v) => v == null || v.isEmpty ? 'Enter ID number' : null,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          ElevatedButton.icon(
                            onPressed: _pickIdImage,
                            icon: const Icon(Icons.upload_file),
                            label: const Text('Upload ID'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Color(0xFFFFD700),
                              foregroundColor: Colors.black,
                            ),
                          ),
                          const SizedBox(width: 16),
                          if (_idImage != null)
                            Expanded(
                              child: Text(
                                _idImage!.name,
                                style: const TextStyle(color: Colors.white70),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                      ),
                      if (_idImage == null)
                        const Padding(
                          padding: EdgeInsets.only(top: 8.0),
                          child: Text('No file selected', style: TextStyle(color: Colors.redAccent)),
                        ),
                      const SizedBox(height: 24),
                      if (_status == 'pending')
                        const Center(
                          child: Column(
                            children: [
                              CircularProgressIndicator(color: Color(0xFFFFD700)),
                              SizedBox(height: 12),
                              Text('Verification pending...', style: TextStyle(color: Colors.white70)),
                            ],
                          ),
                        )
                      else
                        ElevatedButton(
                          onPressed: _isSubmitting ? null : _submitVerification,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Color(0xFFFFD700),
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: _isSubmitting
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
                                  ),
                                )
                              : const Text('Submit for Verification', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
} 