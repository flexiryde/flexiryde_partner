import 'package:flutter/material.dart';
import 'package:elites_chauffeur_partner/models/order.dart';
import 'package:elites_chauffeur_partner/theme/app_theme.dart';

class StatusBadge extends StatelessWidget {
  final OrderStatus status;

  const StatusBadge({
    super.key,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: _getStatusColor().withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _getStatusColor().withOpacity(0.3),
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
      case OrderStatus.pending:
        return Colors.orange;
      case OrderStatus.confirmed:
        return Colors.blue;
      case OrderStatus.ongoing:
        return Colors.purple;
      case OrderStatus.completed:
        return Colors.grey;
      case OrderStatus.cancelled:
        return AppTheme.errorColor;
      case OrderStatus.rejected:
        return AppTheme.errorColor;
    }
  }

  String _getStatusText() {
    switch (status) {
      case OrderStatus.pending:
        return 'PENDING';
      case OrderStatus.confirmed:
        return 'APPROVED';
      case OrderStatus.ongoing:
        return 'ACTIVE';
      case OrderStatus.completed:
        return 'COMPLETED';
      case OrderStatus.cancelled:
        return 'CANCELLED';
      case OrderStatus.rejected:
        return 'REJECTED';
    }
  }
} 