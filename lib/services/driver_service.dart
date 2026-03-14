import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/driver.dart';

class DriverService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Stream all drivers for a specific partner
  static Stream<List<Driver>> getDriversForPartner(String partnerId) {
    return _firestore
        .collection('drivers')
        .where('partnerId', isEqualTo: partnerId)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) => Driver.fromFirestore(doc)).toList();
        });
  }

  // Set general configuration for a secondary Firebase app if needed
  static Future<String> createDriverAccount({
    required String partnerId,
    required String fullName,
    required String email,
    required String password,
    required String phoneNumber,
    String? driverLicenseUrl,
    String? profilePictureUrl,
    String? driverLicenseNumber,
    DateTime? driverLicenseExpiry,
  }) async {
    // 1. We create a secondary Firebase app to sign up the new user
    // without logging out the current partner.
    FirebaseApp? tempApp;
    try {
      tempApp = await Firebase.initializeApp(
        name: 'TemporaryDriverAuthApp',
        options: Firebase.app().options, // reuse existing options
      );

      // 2. Create the user in Auth
      final UserCredential userCredential = await FirebaseAuth.instanceFor(
        app: tempApp,
      ).createUserWithEmailAndPassword(email: email, password: password);

      final newUserId = userCredential.user!.uid;

      // 3. Create the driver document in Firestore using the Main App instance
      final driver = Driver(
        id: newUserId,
        partnerId: partnerId,
        fullName: fullName,
        phoneNumber: phoneNumber,
        email: email,
        profilePictureUrl: profilePictureUrl,
        driverLicenseUrl: driverLicenseUrl,
        driverLicenseNumber: driverLicenseNumber,
        driverLicenseExpiry: driverLicenseExpiry,
        status: DriverStatus.pending, // Newly created are pending by default
        createdAt: DateTime.now(),
        isActive: true,
      );

      await _firestore
          .collection('drivers')
          .doc(newUserId)
          .set(driver.toFirestore());

      return newUserId;
    } catch (e) {
      throw Exception('Failed to create driver account: $e');
    } finally {
      // Clean up the secondary app to prevent memory leaks and issues
      if (tempApp != null) {
        await tempApp.delete();
      }
    }
  }

  // Update existing driver profile
  static Future<void> updateDriver(Driver driver) async {
    await _firestore
        .collection('drivers')
        .doc(driver.id)
        .update(driver.toFirestore());
  }

  // Delete driver
  static Future<void> deleteDriver(String driverId) async {
    // Note: This only deletes the Firestore doc.
    // Usually, you might also want to delete the Auth user,
    // which requires backend functions or reauthenticating.
    await _firestore.collection('drivers').doc(driverId).delete();
  }

  // Simple query to verify if an email belongs to a driver
  static Future<bool> isDriverEmail(String email) async {
    final query =
        await _firestore
            .collection('drivers')
            .where('email', isEqualTo: email)
            .limit(1)
            .get();

    return query.docs.isNotEmpty;
  }

  // Upload an image to Firebase Storage and return its download URL
  static Future<String?> uploadDriverImage(
    File image,
    String driverId,
    String imageType,
  ) async {
    try {
      final String fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
      final Reference ref = FirebaseStorage.instance
          .ref()
          .child('drivers')
          .child(driverId)
          .child(imageType)
          .child(fileName);

      final UploadTask uploadTask = ref.putFile(image);
      final TaskSnapshot snapshot = await uploadTask;
      final String downloadUrl = await snapshot.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      throw Exception('Failed to upload image: $e');
    }
  }
}
