import 'package:flutter/material.dart';
import '../models/onboarding_data.dart';

/// Controller for managing multi-step onboarding flow state
class OnboardingController extends ChangeNotifier {
  OnboardingData _data = OnboardingData();
  int _currentStep = 1;
  final int totalSteps = 5;

  OnboardingData get data => _data;
  int get currentStep => _currentStep;
  int get totalStepsCount => totalSteps;

  bool get canGoNext {
    return _data.isStepComplete(_currentStep);
  }

  bool get canGoBack => _currentStep > 1;

  bool get isLastStep => _currentStep == totalSteps;

  bool get isFirstStep => _currentStep == 1;

  /// Navigate to next step
  void nextStep() {
    if (_currentStep < totalSteps && canGoNext) {
      _currentStep++;
      notifyListeners();
    }
  }

  /// Navigate to previous step
  void previousStep() {
    if (_currentStep > 1) {
      _currentStep--;
      notifyListeners();
    }
  }

  /// Jump to specific step
  void goToStep(int step) {
    if (step >= 1 && step <= totalSteps) {
      _currentStep = step;
      notifyListeners();
    }
  }

  /// Update account type (Step 1)
  void setAccountType(String type) {
    _data.accountType = type;
    notifyListeners();
  }

  /// Update personal information (Step 2)
  void updatePersonalInfo({
    String? firstName,
    String? lastName,
    String? email,
    String? phone,
    String? password,
    String? country,
    String? state,
    String? city,
  }) {
    if (firstName != null) _data.firstName = firstName;
    if (lastName != null) _data.lastName = lastName;
    if (email != null) _data.email = email;
    if (phone != null) _data.phone = phone;
    if (password != null) _data.password = password;
    if (country != null) _data.country = country;
    if (state != null) _data.state = state;
    if (city != null) _data.city = city;
    notifyListeners();
  }

  /// Update company information (Step 3)
  void updateCompanyInfo({
    String? companyName,
    String? registrationNumber,
    String? taxId,
    String? companyAddress,
    String? companyPhone,
    String? companyEmail,
    List<String>? companyDocuments,
  }) {
    if (companyName != null) _data.companyName = companyName;
    if (registrationNumber != null) _data.registrationNumber = registrationNumber;
    if (taxId != null) _data.taxId = taxId;
    if (companyAddress != null) _data.companyAddress = companyAddress;
    if (companyPhone != null) _data.companyPhone = companyPhone;
    if (companyEmail != null) _data.companyEmail = companyEmail;
    if (companyDocuments != null) _data.companyDocuments = companyDocuments;
    notifyListeners();
  }

  /// Update verification status (Step 4)
  void setEmailVerified(bool verified) {
    _data.emailVerified = verified;
    notifyListeners();
  }

  void setPhoneVerified(bool verified) {
    _data.phoneVerified = verified;
    notifyListeners();
  }

  void setEmailVerificationCode(String? code) {
    _data.emailVerificationCode = code;
    notifyListeners();
  }

  void setPhoneVerificationCode(String? code) {
    _data.phoneVerificationCode = code;
    notifyListeners();
  }

  /// Update terms agreement (Step 5)
  void setAgreedToTerms(bool agreed) {
    _data.agreedToTerms = agreed;
    notifyListeners();
  }

  /// Reset controller
  void reset() {
    _data = OnboardingData();
    _currentStep = 1;
    notifyListeners();
  }
}
