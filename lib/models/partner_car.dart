import 'package:cloud_firestore/cloud_firestore.dart';

class PartnerCar {
  final String id; // Firestore document ID
  final String model;
  final String brand;
  final String imageAsset;
  final String pricePerDay;
  bool isActive;
  
  // Additional fields from add_car_screen
  final String? year;
  final String? exteriorColor;
  final String? interiorColor;
  final double? priceDropOff;
  final double? priceFullDay;
  final String? about;
  final String? note;
  
  // Car details (nested object)
  final int? seats;
  final String? fuel;
  
  // Benefits (nested object)
  final bool? hasWifi;
  final bool? hasAirConditioner;
  final bool? hasRefreshments;
  final bool? hasBluetooth;
  
  // Extra services (nested object)
  final bool? offersSecurity;
  final double? securityPrice;
  final bool? offersBodyguards;
  final double? bodyguardPrice;
  
  // Additional fields
  final List<String>? imageUrls;
  final String? coverImageUrl;
  final DateTime? createdAt;

  PartnerCar({
    required this.id,
    required this.model,
    required this.brand,
    required this.imageAsset,
    required this.pricePerDay,
    this.isActive = true,
    this.year,
    this.exteriorColor,
    this.interiorColor,
    this.priceDropOff,
    this.priceFullDay,
    this.about,
    this.note,
    this.seats,
    this.fuel,
    this.hasWifi,
    this.hasAirConditioner,
    this.hasRefreshments,
    this.hasBluetooth,
    this.offersSecurity,
    this.securityPrice,
    this.offersBodyguards,
    this.bodyguardPrice,
    this.imageUrls,
    this.coverImageUrl,
    this.createdAt,
  });

  // Factory constructor to create a PartnerCar from a Firestore document
  factory PartnerCar.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    // Extract nested objects
    Map<String, dynamic> details = data['details'] ?? {};
    Map<String, dynamic> benefits = data['benefits'] ?? {};
    Map<String, dynamic> extraServices = data['extraServices'] ?? {};
    Map<String, dynamic> securityService = extraServices['security'] ?? {};
    Map<String, dynamic> bodyguardService = extraServices['bodyguards'] ?? {};
    
    return PartnerCar(
      id: doc.id,
      model: data['model'] ?? 'No Model',
      brand: data['brand'] ?? 'No Brand',
      imageAsset: data['coverImageUrl'] ?? 'assets/images/home/car_placeholder_1.png', 
      pricePerDay: data['priceFullDay'] != null ? 'N${data['priceFullDay'].toStringAsFixed(0)}/day' : 'N/A',
      isActive: data['isAvailable'] ?? true,
      year: data['year']?.toString(),
      exteriorColor: data['exteriorColor'],
      interiorColor: data['interiorColor'],
      priceDropOff: data['priceDropOff']?.toDouble(),
      priceFullDay: data['priceFullDay']?.toDouble(),
      about: data['about'],
      note: data['note'],
      seats: details['seats'],
      fuel: details['fuel'],
      hasWifi: benefits['wifi'],
      hasAirConditioner: benefits['ac'],
      hasRefreshments: benefits['refreshments'],
      hasBluetooth: benefits['bluetooth'],
      offersSecurity: securityService['offered'],
      securityPrice: securityService['price']?.toDouble(),
      offersBodyguards: bodyguardService['offered'],
      bodyguardPrice: bodyguardService['price']?.toDouble(),
      imageUrls: data['imageUrls'] != null ? List<String>.from(data['imageUrls']) : null,
      coverImageUrl: data['coverImageUrl'],
      createdAt: data['createdAt']?.toDate(),
    );
  }
}
