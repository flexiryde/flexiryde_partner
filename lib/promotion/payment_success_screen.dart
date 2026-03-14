import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class PaymentSuccessScreen extends StatelessWidget {
  final VoidCallback onViewInsights;
  const PaymentSuccessScreen({super.key, required this.onViewInsights});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Payment Success')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle, color: AppTheme.successColor, size: 96),
            const SizedBox(height: 24),
            Text(
              'Your ad has been promoted!',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: onViewInsights,
              style: AppTheme.primaryButtonStyle,
              child: const Text('View Promotion Insights'),
            ),
          ],
        ),
      ),
    );
  }
}
