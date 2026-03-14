import 'package:flutter/material.dart';
import 'package:elites_chauffeur_partner/models/order.dart';
import 'package:elites_chauffeur_partner/widgets/status_badge.dart';
import 'package:elites_chauffeur_partner/theme/app_theme.dart';

class BookingCard extends StatelessWidget {
  final Order order;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;
  final VoidCallback? onEndRide;
  final VoidCallback? onViewDetails;

  const BookingCard({
    super.key,
    required this.order,
    this.onApprove,
    this.onReject,
    this.onEndRide,
    this.onViewDetails,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header with car info and status
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Car image
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: order.carData['coverImageUrl'] != null
                      ? Image.network(
                          order.carData['coverImageUrl'],
                          width: 80,
                          height: 60,
                          fit: BoxFit.cover,
                          errorBuilder: (c, e, s) => Container(
                            width: 80,
                            height: 60,
                            color: AppTheme.surfaceColor,
                            child: Icon(Icons.directions_car, color: AppTheme.textTertiary),
                          ),
                        )
                      : Container(
                          width: 80,
                          height: 60,
                          color: AppTheme.surfaceColor,
                          child: Icon(Icons.directions_car, color: AppTheme.textTertiary),
                        ),
                ),
                const SizedBox(width: 16),
                // Car details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${order.carData['brand'] ?? ''} ${order.carData['model'] ?? ''}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        order.customerName,
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '₦${order.totalAmount.toStringAsFixed(0)}',
                        style: TextStyle(
                          color: AppTheme.accentColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
                // Status badge
                StatusBadge(status: order.status),
              ],
            ),
          ),
          
          // Booking details
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                _buildDetailRow(Icons.calendar_today, 'Dates', _formatDateRange()),
                if (order.pickupLocation?.isNotEmpty == true)
                  _buildDetailRow(Icons.location_on, 'Pickup', order.pickupLocation!),
                if (order.dropoffLocation?.isNotEmpty == true)
                  _buildDetailRow(Icons.location_on, 'Dropoff', order.dropoffLocation!),
                _buildDetailRow(Icons.access_time, 'Duration', '${order.durationInDays} days'),
              ],
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Action buttons
          if (_shouldShowActions()) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: _buildActionButtons(),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppTheme.accentColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(icon, color: AppTheme.accentColor, size: 14),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: AppTheme.textTertiary,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  value,
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildActionButtons() {
    final buttons = <Widget>[];

    switch (order.status) {
      case OrderStatus.pending:
        buttons.addAll([
          Expanded(
            child: ElevatedButton.icon(
              onPressed: onReject,
              icon: Icon(Icons.cancel, color: AppTheme.primaryColor, size: 18),
              label: Text(
                'Reject',
                style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.errorColor,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: onApprove,
              icon: Icon(Icons.check_circle, color: AppTheme.primaryColor, size: 18),
              label: Text(
                'Approve',
                style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.successColor,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ]);
        break;
        
      case OrderStatus.ongoing:
        buttons.addAll([
          Expanded(
            child: ElevatedButton.icon(
              onPressed: onEndRide,
              icon: Icon(Icons.stop_circle, color: AppTheme.primaryColor, size: 18),
              label: Text(
                'End Ride',
                style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accentColor,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ]);
        break;
        
      default:
        // For other statuses, show view details button
        buttons.add(
          Expanded(
            child: ElevatedButton.icon(
              onPressed: onViewDetails,
              icon: Icon(Icons.visibility, color: AppTheme.primaryColor, size: 18),
              label: Text(
                'View Details',
                style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.infoColor,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        );
    }

    return buttons;
  }

  bool _shouldShowActions() {
    return order.status == OrderStatus.pending || 
           order.status == OrderStatus.ongoing ||
           onViewDetails != null;
  }

  String _formatDateRange() {
    final start = _formatDate(order.startDate);
    final end = _formatDate(order.endDate);
    return '$start - $end';
  }

  String _formatDate(DateTime date) {
    return "${date.day}/${date.month}/${date.year}";
  }
} 