import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'booking_migration_service.dart';

class MigrationScript {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Run the complete migration process
  static Future<void> runMigration() async {
    try {
      print('🚀 Starting booking migration...');

      // Check if user is authenticated
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('User not authenticated. Please sign in first.');
      }

      // Step 1: Backup existing data
      await _backupExistingData();

      // Step 2: Migrate all bookings
      await _migrateAllBookings();

      // Step 3: Verify migration
      await _verifyMigration();

      print('✅ Migration completed successfully!');
    } catch (e) {
      print('❌ Migration failed: $e');
      rethrow;
    }
  }

  /// Backup existing booking data
  static Future<void> _backupExistingData() async {
    print('📦 Creating backup of existing bookings...');

    try {
      final bookingsSnapshot = await _firestore.collection('bookings').get();
      final backupData = {
        'timestamp': FieldValue.serverTimestamp(),
        'totalBookings': bookingsSnapshot.docs.length,
        'bookings':
            bookingsSnapshot.docs
                .map((doc) => {'id': doc.id, 'data': doc.data()})
                .toList(),
      };

      await _firestore.collection('backups').add(backupData);
      print('✅ Backup created with ${bookingsSnapshot.docs.length} bookings');
    } catch (e) {
      print('⚠️ Warning: Could not create backup: $e');
    }
  }

  /// Migrate all existing bookings
  static Future<void> _migrateAllBookings() async {
    print('🔄 Migrating bookings to unified format...');

    try {
      await BookingMigrationService.migrateAllBookings();
      print('✅ All bookings migrated successfully');
    } catch (e) {
      print('❌ Migration failed: $e');
      rethrow;
    }
  }

  /// Verify the migration was successful
  static Future<void> _verifyMigration() async {
    print('🔍 Verifying migration...');

    try {
      final bookingsSnapshot = await _firestore.collection('bookings').get();
      int migratedCount = 0;
      int totalCount = bookingsSnapshot.docs.length;

      for (final doc in bookingsSnapshot.docs) {
        final data = doc.data();

        // Check if booking has unified format fields
        if (data.containsKey('bookingType') &&
            data.containsKey('subTotal') &&
            data.containsKey('customerId')) {
          migratedCount++;
        }
      }

      print('📊 Migration verification results:');
      print('   Total bookings: $totalCount');
      print('   Migrated bookings: $migratedCount');
      print(
        '   Success rate: ${((migratedCount / totalCount) * 100).toStringAsFixed(1)}%',
      );

      if (migratedCount < totalCount) {
        print('⚠️ Warning: Some bookings may not have been migrated properly');
      } else {
        print('✅ All bookings successfully migrated to unified format');
      }
    } catch (e) {
      print('❌ Verification failed: $e');
    }
  }

  /// Check migration status without running migration
  static Future<Map<String, dynamic>> checkMigrationStatus() async {
    try {
      final bookingsSnapshot = await _firestore.collection('bookings').get();
      int unifiedCount = 0;
      int customerFormatCount = 0;
      int partnerFormatCount = 0;
      int unknownFormatCount = 0;

      for (final doc in bookingsSnapshot.docs) {
        final data = doc.data();

        if (data.containsKey('bookingType') && data.containsKey('subTotal')) {
          unifiedCount++;
        } else if (data.containsKey('userId')) {
          customerFormatCount++;
        } else if (data.containsKey('customerId')) {
          partnerFormatCount++;
        } else {
          unknownFormatCount++;
        }
      }

      return {
        'totalBookings': bookingsSnapshot.docs.length,
        'unifiedFormat': unifiedCount,
        'customerFormat': customerFormatCount,
        'partnerFormat': partnerFormatCount,
        'unknownFormat': unknownFormatCount,
        'migrationNeeded': customerFormatCount > 0 || partnerFormatCount > 0,
        'migrationProgress':
            unifiedCount > 0
                ? (unifiedCount / bookingsSnapshot.docs.length) * 100
                : 0,
      };
    } catch (e) {
      throw Exception('Failed to check migration status: $e');
    }
  }

  /// Rollback migration (restore from backup)
  static Future<void> rollbackMigration() async {
    print('🔄 Rolling back migration...');

    try {
      // Get the latest backup
      final backupSnapshot =
          await _firestore
              .collection('backups')
              .orderBy('timestamp', descending: true)
              .limit(1)
              .get();

      if (backupSnapshot.docs.isEmpty) {
        throw Exception('No backup found to rollback to');
      }

      final backupData = backupSnapshot.docs.first.data();
      final bookings = backupData['bookings'] as List;

      // Clear current bookings
      final currentBookings = await _firestore.collection('bookings').get();
      final batch = _firestore.batch();

      for (final doc in currentBookings.docs) {
        batch.delete(doc.reference);
      }

      // Restore from backup
      for (final booking in bookings) {
        final id = booking['id'] as String;
        final data = booking['data'] as Map<String, dynamic>;
        final docRef = _firestore.collection('bookings').doc(id);
        batch.set(docRef, data);
      }

      await batch.commit();
      print('✅ Rollback completed successfully');
    } catch (e) {
      print('❌ Rollback failed: $e');
      rethrow;
    }
  }

  /// Test migration on a single booking
  static Future<void> testMigrationOnSingleBooking(String bookingId) async {
    print('🧪 Testing migration on booking: $bookingId');

    try {
      final doc = await _firestore.collection('bookings').doc(bookingId).get();
      if (!doc.exists) {
        throw Exception('Booking not found');
      }

      final data = doc.data() as Map<String, dynamic>;
      Map<String, dynamic> migratedData;

      if (data.containsKey('userId')) {
        // Customer app format
        migratedData = BookingMigrationService.migrateCustomerBooking(data);
        print('📝 Detected customer app format');
      } else if (data.containsKey('customerId')) {
        // Partner app format
        migratedData = BookingMigrationService.migratePartnerOrder(data);
        print('📝 Detected partner app format');
      } else {
        throw Exception('Unknown booking format');
      }

      print('✅ Migration test successful');
      print('📊 Migrated fields: ${migratedData.keys.toList()}');

      // Show key differences
      print('🔍 Key changes:');
      if (data.containsKey('userId') &&
          migratedData.containsKey('customerId')) {
        print('   userId → customerId');
      }
      if (data.containsKey('carModel') && migratedData.containsKey('carData')) {
        print('   carModel/carBrand → carData (nested)');
      }
      if (migratedData.containsKey('bookingType')) {
        print('   Added: bookingType');
      }
      if (migratedData.containsKey('subTotal')) {
        print('   Added: subTotal, extrasTotal');
      }
    } catch (e) {
      print('❌ Test migration failed: $e');
      rethrow;
    }
  }
}
