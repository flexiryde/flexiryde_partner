import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'notification_service.dart';

class VerificationService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseStorage _storage = FirebaseStorage.instance;

  static String get _currentPartnerId => _auth.currentUser?.uid ?? '';

  /// Stream for real-time verification status updates
  static Stream<String> getVerificationStatusStream() {
    return _firestore
        .collection('partner_verifications')
        .doc(_currentPartnerId)
        .snapshots()
        .map((doc) {
          if (doc.exists) {
            return (doc.data()?['status'] as String?) ?? 'none';
          }
          return 'none';
        });
  }

  /// Fetch the current verification status (one-time)
  static Future<String> getCurrentVerificationStatus() async {
    final doc =
        await _firestore
            .collection('partner_verifications')
            .doc(_currentPartnerId)
            .get();
    if (doc.exists) {
      return (doc.data()?['status'] as String?) ?? 'none';
    }
    return 'none';
  }

  /// Get the full verification data for pre-filling or status display
  static Future<Map<String, dynamic>?> getVerificationData() async {
    final doc =
        await _firestore
            .collection('partner_verifications')
            .doc(_currentPartnerId)
            .get();
    if (doc.exists) {
      return doc.data();
    }
    return null;
  }

  /// Stream the full verification document
  static Stream<Map<String, dynamic>?> getVerificationDataStream() {
    return _firestore
        .collection('partner_verifications')
        .doc(_currentPartnerId)
        .snapshots()
        .map((doc) => doc.exists ? doc.data() : null);
  }

  /// Upload a verification document to Firebase Storage
  /// Returns the download URL
  static Future<String> uploadVerificationDocument(
    File file,
    String fileName,
  ) async {
    final storagePath = 'partner_verifications/$_currentPartnerId/$fileName';
    debugPrint('📤 Uploading verification doc to: $storagePath');

    final ref = _storage.ref(storagePath);
    final uploadTask = await ref.putFile(file);
    debugPrint('✅ Upload complete. State: ${uploadTask.state}');

    final downloadUrl = await ref.getDownloadURL();
    debugPrint('🔗 Download URL: $downloadUrl');
    return downloadUrl;
  }

  /// Submit a full verification request
  static Future<void> submitVerification(Map<String, dynamic> data) async {
    final submissionData = {
      ...data,
      'partnerId': _currentPartnerId,
      'status': 'pending',
      'rejectionReason': null,
      'submittedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'reviewedAt': null,
      'reviewedBy': null,
    };

    await _firestore
        .collection('partner_verifications')
        .doc(_currentPartnerId)
        .set(submissionData, SetOptions(merge: false));

    // Also update the partner's main document
    await _firestore.collection('partners').doc(_currentPartnerId).set({
      'verificationStatus': 'pending',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // Send notification
    await NotificationService.sendVerificationNotification(
      userId: _currentPartnerId,
      status: 'pending',
    );
  }

  /// Update verification status (used by admin)
  static Future<void> setVerificationStatus(
    String status, {
    String? reason,
  }) async {
    await _firestore
        .collection('partner_verifications')
        .doc(_currentPartnerId)
        .set({
          'status': status,
          'rejectionReason': reason,
          'reviewedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

    // Also update partner main doc
    await _firestore.collection('partners').doc(_currentPartnerId).set({
      'verificationStatus': status,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await NotificationService.sendVerificationNotification(
      userId: _currentPartnerId,
      status: status,
      reason: reason,
    );
  }
}
