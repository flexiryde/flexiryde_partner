# Promotion Payment Webhook Verification Setup Guide

This guide explains how to set up secure payment verification for promotion payments using Paystack webhooks.

## 🔒 Security Overview

**Why Webhook Verification is Critical:**
- Client-side payment status cannot be trusted
- Users can manipulate payment responses
- Webhooks provide server-side verification from Paystack
- Ensures only verified payments activate promotions

## 🏗️ Architecture

```
1. User initiates payment → Creates pending record in Firestore
2. Paystack processes payment → Sends webhook to Firebase Function
3. Firebase Function verifies payment → Updates status and activates promotion
4. User receives real-time notification → Promotion is now active
```

## 📋 Setup Steps

### 1. Firebase Functions Deployment

Deploy the webhook handler to Firebase:

```bash
# Navigate to functions directory
cd functions

# Install dependencies
npm install

# Deploy functions
firebase deploy --only functions
```

### 2. Paystack Webhook Configuration

1. **Log into Paystack Dashboard**
2. **Go to Settings → Webhooks**
3. **Add Webhook URL:**
   ```
   https://your-region-your-project.cloudfunctions.net/handlePaystackWebhook
   ```
4. **Select Events:**
   - `charge.success`
   - `charge.failed`
   - `transfer.success`
   - `transfer.failed`

### 3. Environment Variables

Set up environment variables in Firebase Functions:

```bash
firebase functions:config:set paystack.secret_key="sk_test_your_secret_key"
firebase functions:config:set paystack.webhook_secret="your_webhook_secret"
```

### 4. Webhook Signature Verification

Uncomment and implement signature verification in `functions/index.js`:

```javascript
const crypto = require('crypto');

function verifyWebhookSignature(signature, body, secret) {
  const hash = crypto
    .createHmac('sha512', secret)
    .update(JSON.stringify(body))
    .digest('hex');
  
  return hash === signature;
}
```

## 🔄 Payment Flow

### Step 1: Payment Initiation
```dart
// User clicks "Pay & Start Promotion"
final paymentInitiated = await PromotionService.instance.processPayment(
  amount: total,
  email: userEmail,
  carId: carId,
  planId: planId,
  context: context,
);
```

### Step 2: Pending Record Creation
```javascript
// Creates record in 'promotion_payments' collection
{
  reference: 'PROMO_1234567890',
  carId: 'car_123',
  partnerId: 'partner_456',
  planId: '30_days',
  amount: 10500.0,
  email: 'user@example.com',
  status: 'pending',
  createdAt: Timestamp,
  updatedAt: Timestamp
}
```

### Step 3: Webhook Processing
```javascript
// Firebase Function receives webhook
case 'charge.success':
  await handleSuccessfulPayment(data);
  break;
case 'charge.failed':
  await handleFailedPayment(data);
  break;
```

### Step 4: Promotion Activation
```javascript
// Creates record in 'promotions' collection
{
  carId: 'car_123',
  partnerId: 'partner_456',
  planId: '30_days',
  amount: 10500.0,
  startDate: Timestamp,
  endDate: Timestamp, // 30 days from now
  isActive: true,
  paystackReference: 'PROMO_1234567890'
}
```

## 📊 Database Schema

### Collection: `promotion_payments`
```javascript
{
  reference: 'PROMO_1234567890', // Unique payment reference
  carId: 'car_123',              // Car being promoted
  partnerId: 'partner_456',      // Partner ID
  planId: '30_days',             // Promotion plan
  amount: 10500.0,               // Payment amount
  email: 'user@example.com',     // User email
  status: 'pending|completed|failed',
  paystackReference: 'PROMO_1234567890',
  createdAt: Timestamp,
  updatedAt: Timestamp,
  completedAt: Timestamp,        // When webhook confirmed
  failedAt: Timestamp,           // When webhook failed
  failureReason: 'string'        // Failure reason
}
```

### Collection: `promotions`
```javascript
{
  carId: 'car_123',              // Car being promoted
  partnerId: 'partner_456',      // Partner ID
  planId: '30_days',             // Promotion plan
  amount: 10500.0,               // Payment amount
  startDate: Timestamp,          // When promotion starts
  endDate: Timestamp,            // When promotion ends
  isActive: true,                // Promotion status
  paystackReference: 'PROMO_1234567890',
  createdAt: Timestamp,
  updatedAt: Timestamp
}
```

## 🔔 Notifications

### Success Notification
```javascript
{
  title: 'Promotion Activated! 🎉',
  message: 'Your car promotion has been successfully activated for ₦10,500.00. Your car will now appear at the top of search results.',
  type: 'promotion_activated',
  additionalData: {
    carId: 'car_123',
    planId: '30_days',
    amount: 10500.0,
    reference: 'PROMO_1234567890'
  }
}
```

### Failure Notification
```javascript
{
  title: 'Promotion Payment Failed',
  message: 'Your promotion payment of ₦10,500.00 failed. Reason: Insufficient funds. Please try again.',
  type: 'promotion_payment_failed',
  additionalData: {
    carId: 'car_123',
    planId: '30_days',
    amount: 10500.0,
    reference: 'PROMO_1234567890',
    failureReason: 'Insufficient funds'
  }
}
```

## 🧪 Testing

### 1. Test Webhook Endpoint
```bash
# Test webhook locally
curl -X POST http://localhost:5001/your-project/your-region/handlePaystackWebhook \
  -H "Content-Type: application/json" \
  -H "x-paystack-signature: test_signature" \
  -d '{
    "event": "charge.success",
    "data": {
      "reference": "PROMO_1234567890",
      "amount": 1050000,
      "customer": {"email": "test@example.com"},
      "metadata": {}
    }
  }'
```

### 2. Test Payment Flow
1. Use Paystack test card: `5061460166976054667`
2. Complete payment in app
3. Check Firestore for pending record
4. Verify webhook processes payment
5. Confirm promotion is activated

### 3. Monitor Logs
```bash
# View Firebase Function logs
firebase functions:log --only handlePaystackWebhook
```

## 🚨 Error Handling

### Common Issues
1. **Webhook not received**: Check Paystack webhook URL
2. **Signature verification fails**: Verify webhook secret
3. **Payment not found**: Check reference format
4. **Promotion not activated**: Check Firestore permissions

### Debugging
```javascript
// Add logging to webhook handler
console.log('Webhook received:', JSON.stringify(body, null, 2));
console.log('Processing event:', event);
console.log('Payment reference:', data.reference);
```

## 🔧 Production Checklist

- [ ] Deploy Firebase Functions
- [ ] Configure Paystack webhook URL
- [ ] Set environment variables
- [ ] Enable signature verification
- [ ] Test payment flow
- [ ] Monitor webhook logs
- [ ] Set up error alerts
- [ ] Document webhook events

## 📈 Monitoring

### Key Metrics to Track
- Webhook delivery rate
- Payment success rate
- Promotion activation time
- Error rates by type

### Alerts to Set Up
- Webhook delivery failures
- Payment verification errors
- High failure rates
- Function execution errors

## 🔐 Security Best Practices

1. **Always verify webhook signatures**
2. **Use HTTPS for webhook URLs**
3. **Validate payment amounts**
4. **Check for duplicate processing**
5. **Log all webhook events**
6. **Use environment variables for secrets**
7. **Implement rate limiting**
8. **Monitor for suspicious activity**

This webhook verification system ensures that only legitimate payments activate promotions, providing security and reliability for your payment processing. 