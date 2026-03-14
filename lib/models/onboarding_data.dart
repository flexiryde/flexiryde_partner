/// Data model for onboarding flow state
class OnboardingData {
  // Step 1: Category
  String? accountType; // 'individual' or 'company'

  // Step 2: Personal Information
  String? firstName;
  String? lastName;
  String? email;
  String? phone;
  String? password;
  String? country;
  String? state;
  String? city;

  // Step 3: Company Information (only if accountType == 'company')
  String? companyName;
  String? registrationNumber;
  String? taxId;
  String? companyAddress;
  String? companyPhone;
  String? companyEmail;
  List<String>? companyDocuments; // URLs of uploaded documents

  // Step 4: Verification
  bool emailVerified = false;
  bool phoneVerified = false;
  String? emailVerificationCode;
  String? phoneVerificationCode;

  // Step 5: Summary
  bool agreedToTerms = false;

  OnboardingData({
    this.accountType,
    this.firstName,
    this.lastName,
    this.email,
    this.phone,
    this.password,
    this.country,
    this.state,
    this.city,
    this.companyName,
    this.registrationNumber,
    this.taxId,
    this.companyAddress,
    this.companyPhone,
    this.companyEmail,
    this.companyDocuments,
    this.emailVerified = false,
    this.phoneVerified = false,
    this.emailVerificationCode,
    this.phoneVerificationCode,
    this.agreedToTerms = false,
  });

  /// Convert to Firestore map for partner document
  Map<String, dynamic> toFirestore() {
    final data = <String, dynamic>{
      'firstName': firstName ?? '',
      'lastName': lastName ?? '',
      'email': email ?? '',
      'phone': phone ?? '',
      'country': country ?? '',
      'state': state ?? '',
      'city': city ?? '',
      'accountType': accountType ?? 'individual',
      'emailVerified': emailVerified,
      'phoneVerified': phoneVerified,
      'createdAt': DateTime.now().toIso8601String(),
    };

    // Add company fields if account type is company
    if (accountType == 'company') {
      data.addAll({
        'companyName': companyName ?? '',
        'registrationNumber': registrationNumber ?? '',
        'taxId': taxId ?? '',
        'companyAddress': companyAddress ?? '',
        'companyPhone': companyPhone ?? '',
        'companyEmail': companyEmail ?? '',
        'companyDocuments': companyDocuments ?? [],
      });
    } else {
      data.addAll({
        'companyName': '',
        'registrationNumber': '',
        'taxId': '',
        'companyAddress': '',
        'companyPhone': '',
        'companyEmail': '',
        'companyDocuments': [],
      });
    }

    return data;
  }

  /// Check if all required fields for current step are filled
  bool isStepComplete(int step) {
    switch (step) {
      case 1:
        return accountType != null;
      case 2:
        return firstName != null &&
            firstName!.isNotEmpty &&
            lastName != null &&
            lastName!.isNotEmpty &&
            email != null &&
            email!.isNotEmpty &&
            phone != null &&
            phone!.isNotEmpty &&
            password != null &&
            password!.isNotEmpty &&
            country != null &&
            country!.isNotEmpty &&
            city != null &&
            city!.isNotEmpty;
      case 3:
        if (accountType != 'company') return true;
        return companyName != null &&
            companyName!.isNotEmpty &&
            registrationNumber != null &&
            registrationNumber!.isNotEmpty &&
            companyAddress != null &&
            companyAddress!.isNotEmpty;
      case 4:
        return emailVerified && (phoneVerified || accountType == 'individual');
      case 5:
        return agreedToTerms;
      default:
        return false;
    }
  }
}
