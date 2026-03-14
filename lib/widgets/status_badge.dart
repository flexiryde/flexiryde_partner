import 'package:flutter/material.dart';
import '../models/unified_booking_model.dart';

class StatusBadge extends StatelessWidget {
  final UnifiedBookingStatus status;

  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: _getStatusColor().withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _getStatusColor().withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Text(
        _getStatusText(),
        style: TextStyle(
          color: _getStatusColor(),
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Color _getStatusColor() {
    switch (status) {
      case UnifiedBookingStatus.pending:
        return Colors.orange;
      case UnifiedBookingStatus.confirmed:
        return Colors.blue;
      case UnifiedBookingStatus.awaitingPayment:
        return Colors.purple;
      case UnifiedBookingStatus.ongoing:
        return Colors.green;
      case UnifiedBookingStatus.completed:
        return Colors.grey;
      case UnifiedBookingStatus.cancelled:
      case UnifiedBookingStatus.rejected:
        return Colors.red;
      case UnifiedBookingStatus.expired:
        return Colors.grey;
    }
  }

  String _getStatusText() {
    switch (status) {
      case UnifiedBookingStatus.pending:
        return 'Pending';
      case UnifiedBookingStatus.confirmed:
        return 'Confirmed';
      case UnifiedBookingStatus.awaitingPayment:
        return 'Awaiting Payment';
      case UnifiedBookingStatus.ongoing:
        return 'Ongoing';
      case UnifiedBookingStatus.completed:
        return 'Completed';
      case UnifiedBookingStatus.cancelled:
        return 'Cancelled';
      case UnifiedBookingStatus.rejected:
        return 'Rejected';
      case UnifiedBookingStatus.expired:
        return 'Expired';
    }
  }
}
