import 'package:flutter/material.dart';
import 'services/migration_script.dart';
import 'theme/app_theme.dart';

class AdminMigrationScreen extends StatefulWidget {
  const AdminMigrationScreen({super.key});

  @override
  State<AdminMigrationScreen> createState() => _AdminMigrationScreenState();
}

class _AdminMigrationScreenState extends State<AdminMigrationScreen> {
  bool _isLoading = false;
  bool _isCheckingStatus = false;
  Map<String, dynamic>? _migrationStatus;
  String? _statusMessage;
  bool _showStatusMessage = false;

  @override
  void initState() {
    super.initState();
    _checkMigrationStatus();
  }

  Future<void> _checkMigrationStatus() async {
    setState(() {
      _isCheckingStatus = true;
      _statusMessage = null;
      _showStatusMessage = false;
    });

    try {
      final status = await MigrationScript.checkMigrationStatus();
      setState(() {
        _migrationStatus = status;
        _isCheckingStatus = false;
      });
    } catch (e) {
      setState(() {
        _statusMessage = 'Error checking migration status: $e';
        _showStatusMessage = true;
        _isCheckingStatus = false;
      });
    }
  }

  Future<void> _runMigration() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(
              'Confirm Migration',
              style: TextStyle(color: AppTheme.textPrimary),
            ),
            content: Text(
              'This will migrate all existing bookings to the unified format. This process cannot be undone. Are you sure you want to continue?',
              style: TextStyle(color: AppTheme.textSecondary),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(
                  'Cancel',
                  style: TextStyle(color: AppTheme.textTertiary),
                ),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.accentColor,
                  foregroundColor: AppTheme.primaryColor,
                ),
                child: const Text('Run Migration'),
              ),
            ],
          ),
    );

    if (confirmed == true) {
      setState(() {
        _isLoading = true;
        _statusMessage = 'Starting migration...';
        _showStatusMessage = true;
      });

      try {
        await MigrationScript.runMigration();
        setState(() {
          _statusMessage = 'Migration completed successfully!';
          _showStatusMessage = true;
          _isLoading = false;
        });

        // Refresh status
        await _checkMigrationStatus();
      } catch (e) {
        setState(() {
          _statusMessage = 'Migration failed: $e';
          _showStatusMessage = true;
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _rollbackMigration() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(
              'Confirm Rollback',
              style: TextStyle(color: AppTheme.errorColor),
            ),
            content: Text(
              'This will rollback the migration and restore the original booking format. This will delete all unified format bookings. Are you sure?',
              style: TextStyle(color: AppTheme.textSecondary),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(
                  'Cancel',
                  style: TextStyle(color: AppTheme.textTertiary),
                ),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.errorColor,
                  foregroundColor: AppTheme.primaryColor,
                ),
                child: const Text('Rollback'),
              ),
            ],
          ),
    );

    if (confirmed == true) {
      setState(() {
        _isLoading = true;
        _statusMessage = 'Rolling back migration...';
        _showStatusMessage = true;
      });

      try {
        await MigrationScript.rollbackMigration();
        setState(() {
          _statusMessage = 'Rollback completed successfully!';
          _showStatusMessage = true;
          _isLoading = false;
        });

        // Refresh status
        await _checkMigrationStatus();
      } catch (e) {
        setState(() {
          _statusMessage = 'Rollback failed: $e';
          _showStatusMessage = true;
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text(
          'Booking Migration',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: AppTheme.backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppTheme.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, color: AppTheme.textPrimary),
            onPressed: _isLoading ? null : _checkMigrationStatus,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Message
            if (_showStatusMessage && _statusMessage != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.only(bottom: 24),
                decoration: BoxDecoration(
                  color:
                      _statusMessage!.contains('Error') ||
                              _statusMessage!.contains('failed')
                          ? AppTheme.errorColor.withOpacity(0.1)
                          : AppTheme.successColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color:
                        _statusMessage!.contains('Error') ||
                                _statusMessage!.contains('failed')
                            ? AppTheme.errorColor.withOpacity(0.3)
                            : AppTheme.successColor.withOpacity(0.3),
                  ),
                ),
                child: Text(
                  _statusMessage!,
                  style: TextStyle(
                    color:
                        _statusMessage!.contains('Error') ||
                                _statusMessage!.contains('failed')
                            ? AppTheme.errorColor
                            : AppTheme.successColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

            // Migration Status Card
            Container(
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
                        Icons.analytics,
                        color: AppTheme.accentColor,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Migration Status',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  if (_isCheckingStatus)
                    Center(
                      child: CircularProgressIndicator(
                        color: AppTheme.accentColor,
                      ),
                    )
                  else if (_migrationStatus != null) ...[
                    _buildStatusRow(
                      'Total Bookings',
                      _migrationStatus!['totalBookings'].toString(),
                    ),
                    _buildStatusRow(
                      'Unified Format',
                      _migrationStatus!['unifiedFormat'].toString(),
                    ),
                    _buildStatusRow(
                      'Customer Format',
                      _migrationStatus!['customerFormat'].toString(),
                    ),
                    _buildStatusRow(
                      'Partner Format',
                      _migrationStatus!['partnerFormat'].toString(),
                    ),
                    if (_migrationStatus!['unknownFormat'] > 0)
                      _buildStatusRow(
                        'Unknown Format',
                        _migrationStatus!['unknownFormat'].toString(),
                      ),

                    const SizedBox(height: 16),

                    // Progress bar
                    LinearProgressIndicator(
                      value: _migrationStatus!['migrationProgress'] / 100,
                      backgroundColor: AppTheme.surfaceColor,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppTheme.accentColor,
                      ),
                    ),

                    const SizedBox(height: 8),
                    Text(
                      'Migration Progress: ${_migrationStatus!['migrationProgress'].toStringAsFixed(1)}%',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Action Buttons
            if (_migrationStatus != null) ...[
              if (_migrationStatus!['migrationNeeded'])
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _runMigration,
                    icon:
                        _isLoading
                            ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppTheme.primaryColor,
                              ),
                            )
                            : Icon(Icons.upgrade, color: AppTheme.primaryColor),
                    label: Text(
                      _isLoading ? 'Migrating...' : 'Run Migration',
                      style: TextStyle(
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.accentColor,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),

              if (_migrationStatus!['unifiedFormat'] > 0) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _isLoading ? null : _rollbackMigration,
                    icon: Icon(Icons.restore, color: AppTheme.errorColor),
                    label: Text(
                      'Rollback Migration',
                      style: TextStyle(
                        color: AppTheme.errorColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: AppTheme.errorColor),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ],

            const SizedBox(height: 32),

            // Information Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.infoColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.infoColor.withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info, color: AppTheme.infoColor, size: 24),
                      const SizedBox(width: 12),
                      Text(
                        'Migration Information',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'This migration will convert all existing bookings to a unified format that works with both customer and partner apps. The process includes:',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildInfoItem('• Automatic backup of existing data'),
                  _buildInfoItem('• Field mapping and data conversion'),
                  _buildInfoItem('• Status enum unification'),
                  _buildInfoItem('• Verification of migration success'),
                  const SizedBox(height: 12),
                  Text(
                    '⚠️ Important: Always test the migration on a development environment first.',
                    style: TextStyle(
                      color: AppTheme.errorColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
          ),
          Text(
            value,
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        text,
        style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
      ),
    );
  }
}
