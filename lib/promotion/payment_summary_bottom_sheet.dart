import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class PaymentSummaryBottomSheet extends StatelessWidget {
  final double subtotal;
  final double tax;
  final double total;
  final VoidCallback onPay;

  const PaymentSummaryBottomSheet({
    super.key,
    required this.subtotal,
    required this.tax,
    required this.total,
    required this.onPay,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Subtotal: ₦${subtotal.toStringAsFixed(2)}'),
          Text('Tax: ₦${tax.toStringAsFixed(2)}'),
          Text(
            'Total: ₦${total.toStringAsFixed(2)}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: onPay,
            style: AppTheme.primaryButtonStyle,
            child: const Text('Pay & Start Promotion'),
          ),
        ],
      ),
    );
  }
}
