import 'package:flutter/material.dart';
import 'services/migration_script.dart';

class MigrationRunner {
  static Future<void> runMigration(BuildContext context) async {
    try {
      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder:
            (context) => const AlertDialog(
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Running migration...'),
                ],
              ),
            ),
      );

      // Check migration status first
      final status = await MigrationScript.checkMigrationStatus();

      if (!status['migrationNeeded']) {
        Navigator.pop(context); // Close loading dialog
        _showSuccessDialog(
          context,
          'No migration needed - all bookings are already in unified format!',
        );
        return;
      }

      // Run the migration
      await MigrationScript.runMigration();

      Navigator.pop(context); // Close loading dialog
      _showSuccessDialog(
        context,
        'Migration completed successfully! All bookings have been converted to unified format.',
      );
    } catch (e) {
      Navigator.pop(context); // Close loading dialog
      _showErrorDialog(context, 'Migration failed: $e');
    }
  }

  static void _showSuccessDialog(BuildContext context, String message) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('✅ Migration Complete'),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
    );
  }

  static void _showErrorDialog(BuildContext context, String message) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('❌ Migration Failed'),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
    );
  }

  static Future<void> checkMigrationStatus(BuildContext context) async {
    try {
      final status = await MigrationScript.checkMigrationStatus();

      String message = '''
Migration Status:
• Total Bookings: ${status['totalBookings']}
• Unified Format: ${status['unifiedFormat']}
• Customer Format: ${status['customerFormat']}
• Partner Format: ${status['partnerFormat']}
• Unknown Format: ${status['unknownFormat']}
• Migration Progress: ${status['migrationProgress'].toStringAsFixed(1)}%

${status['migrationNeeded'] ? '⚠️ Migration is needed!' : '✅ No migration needed'}
''';

      showDialog(
        context: context,
        builder:
            (context) => AlertDialog(
              title: const Text('Migration Status'),
              content: Text(message),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK'),
                ),
                if (status['migrationNeeded'])
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      runMigration(context);
                    },
                    child: const Text('Run Migration'),
                  ),
              ],
            ),
      );
    } catch (e) {
      showDialog(
        context: context,
        builder:
            (context) => AlertDialog(
              title: const Text('Error'),
              content: Text('Failed to check migration status: $e'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK'),
                ),
              ],
            ),
      );
    }
  }
}
