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
  final String? state;
  final String? country;
  final String? vehicleType;
  final String? transmission;
  final String? licensePlate;
  final String? mileage;
  final String? luggageCapacity;
  final String? driverOption;
  final double? selfDriveCautionFee;
  final String? pickupAddress;
  final bool? hasUsbCharging;
  final bool? hasGpsNavigation;
  final bool? hasChildSeat;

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
    this.state,
    this.country,
    this.vehicleType,
    this.transmission,
    this.licensePlate,
    this.mileage,
    this.luggageCapacity,
    this.driverOption,
    this.selfDriveCautionFee,
    this.pickupAddress,
    this.hasUsbCharging,
    this.hasGpsNavigation,
    this.hasChildSeat,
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
      model: data['model']?.toString() ?? 'No Model',
      brand: data['brand']?.toString() ?? 'No Brand',
      imageAsset:
          data['coverImageUrl']?.toString() ??
          'assets/images/home/car_placeholder_1.png',
      pricePerDay:
          data['priceFullDay'] != null
              ? 'N${data['priceFullDay'].toStringAsFixed(0)}/day'
              : 'N/A',
      isActive: data['isAvailable'] ?? true,
      year: data['year']?.toString(),
      exteriorColor: data['exteriorColor']?.toString(),
      interiorColor: data['interiorColor']?.toString(),
      priceDropOff: data['priceDropOff']?.toDouble(),
      priceFullDay: data['priceFullDay']?.toDouble(),
      about: data['about']?.toString(),
      note: data['note']?.toString(),
      seats:
          details['seats'] is int
              ? details['seats']
              : int.tryParse(details['seats']?.toString() ?? ''),
      fuel: details['fuel']?.toString(),
      hasWifi: benefits['wifi'],
      hasAirConditioner: benefits['ac'],
      hasRefreshments: benefits['refreshments'],
      hasBluetooth: benefits['bluetooth'],
      offersSecurity: securityService['offered'],
      securityPrice: securityService['price']?.toDouble(),
      offersBodyguards: bodyguardService['offered'],
      bodyguardPrice: bodyguardService['price']?.toDouble(),
      imageUrls:
          data['imageUrls'] != null
              ? List<String>.from(data['imageUrls'].map((e) => e.toString()))
              : null,
      coverImageUrl: data['coverImageUrl']?.toString(),
      createdAt: data['createdAt']?.toDate(),
      state: data['state']?.toString(),
      country: data['country']?.toString(),
      vehicleType: data['vehicleType']?.toString(),
      transmission: data['transmission']?.toString(),
      licensePlate: data['licensePlate']?.toString(),
      mileage: data['mileage']?.toString(),
      luggageCapacity: data['luggageCapacity']?.toString(),
      driverOption: data['driverOption']?.toString(),
      selfDriveCautionFee: data['selfDriveCautionFee']?.toDouble(),
      pickupAddress: data['pickupAddress']?.toString(),
      hasUsbCharging: benefits['usbCharging'],
      hasGpsNavigation: benefits['gpsNavigation'],
      hasChildSeat: benefits['childSeat'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'model': model,
      'brand': brand,
      'imageAsset': imageAsset,
      'pricePerDay': pricePerDay,
      'isActive': isActive,
      'year': year,
      'exteriorColor': exteriorColor,
      'interiorColor': interiorColor,
      'priceDropOff': priceDropOff,
      'priceFullDay': priceFullDay,
      'about': about,
      'note': note,
      'seats': seats,
      'fuel': fuel,
      'hasWifi': hasWifi,
      'hasAirConditioner': hasAirConditioner,
      'hasRefreshments': hasRefreshments,
      'hasBluetooth': hasBluetooth,
      'offersSecurity': offersSecurity,
      'securityPrice': securityPrice,
      'offersBodyguards': offersBodyguards,
      'bodyguardPrice': bodyguardPrice,
      'imageUrls': imageUrls,
      'coverImageUrl': coverImageUrl,
      'createdAt': createdAt,
      'state': state,
      'country': country,
      'vehicleType': vehicleType,
      'transmission': transmission,
      'licensePlate': licensePlate,
      'mileage': mileage,
      'luggageCapacity': luggageCapacity,
      'driverOption': driverOption,
      'selfDriveCautionFee': selfDriveCautionFee,
      'pickupAddress': pickupAddress,
      'hasUsbCharging': hasUsbCharging,
      'hasGpsNavigation': hasGpsNavigation,
      'hasChildSeat': hasChildSeat,
    };
  }

  static PartnerCar fromMap(Map<String, dynamic> data) {
    return PartnerCar(
      id: data['id']?.toString() ?? '',
      model: data['model']?.toString() ?? '',
      brand: data['brand']?.toString() ?? '',
      imageAsset: data['imageAsset']?.toString() ?? '',
      pricePerDay:
          data['priceFullDay'] != null
              ? 'N${data['priceFullDay'].toStringAsFixed(0)}/day'
              : 'N/A',
      isActive: data['isActive'] ?? true,
      year: data['year']?.toString(),
      exteriorColor: data['exteriorColor']?.toString(),
      interiorColor: data['interiorColor']?.toString(),
      priceDropOff: data['priceDropOff']?.toDouble(),
      priceFullDay: data['priceFullDay']?.toDouble(),
      about: data['about']?.toString(),
      note: data['note']?.toString(),
      seats:
          data['seats'] is int
              ? data['seats']
              : int.tryParse(data['seats']?.toString() ?? ''),
      fuel: data['fuel']?.toString(),
      hasWifi: data['hasWifi'] ?? false,
      hasAirConditioner: data['hasAirConditioner'] ?? false,
      hasRefreshments: data['hasRefreshments'] ?? false,
      hasBluetooth: data['hasBluetooth'] ?? false,
      offersSecurity: data['offersSecurity'] ?? false,
      securityPrice: data['securityPrice']?.toDouble(),
      offersBodyguards: data['offersBodyguards'] ?? false,
      bodyguardPrice: data['bodyguardPrice']?.toDouble(),
      imageUrls:
          data['imageUrls'] != null
              ? List<String>.from(data['imageUrls'].map((e) => e.toString()))
              : [],
      coverImageUrl: data['coverImageUrl']?.toString(),
      createdAt: data['createdAt']?.toDate(),
      state: data['state']?.toString(),
      country: data['country']?.toString(),
      vehicleType: data['vehicleType']?.toString(),
      transmission: data['transmission']?.toString(),
      licensePlate: data['licensePlate']?.toString(),
      mileage: data['mileage']?.toString(),
      luggageCapacity: data['luggageCapacity']?.toString(),
      driverOption: data['driverOption']?.toString(),
      selfDriveCautionFee: data['selfDriveCautionFee']?.toDouble(),
      pickupAddress: data['pickupAddress']?.toString(),
      hasUsbCharging: data['hasUsbCharging'] ?? false,
      hasGpsNavigation: data['hasGpsNavigation'] ?? false,
      hasChildSeat: data['hasChildSeat'] ?? false,
    );
  }
}
