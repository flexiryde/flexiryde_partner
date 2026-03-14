# Partner Booking Management System

This document outlines the comprehensive booking management system implemented for the Elites Chauffeur Partner app.

## Overview

The booking management system allows partners to:
- View and manage all their bookings organized by status
- Approve or reject pending booking requests
- Track payment status and manage active rides
- End rides and enable customer reviews
- Receive real-time notifications for all status changes

## System Architecture

### 1. Order Status Flow

```
Pending → Approved → Paid → Ongoing → Completed
   ↓
Rejected
```

**Status Descriptions:**
- **Pending**: New booking request awaiting partner approval
- **Approved**: Partner approved, waiting for customer payment
- **Paid**: Customer made payment, automatically transitions to Ongoing
- **Ongoing**: Active ride in progress
- **Completed**: Ride finished, customer can leave review
- **Rejected**: Partner rejected the booking request

### 2. Key Components

#### Order Screen (`lib/screens/order_screen.dart`)
- Main booking management interface
- Tabbed view with status-based organization
- Real-time updates using Firestore streams
- Action buttons for each status type

#### Booking Card (`lib/widgets/booking_card.dart`)
- Reusable component for displaying booking information
- Dynamic action buttons based on booking status
- Car details, customer info, and booking dates

#### Status Badge (`lib/widgets/status_badge.dart`)
- Color-coded status indicators
- Consistent styling across the app

#### Notification Service (`lib/services/notification_service.dart`)
- Comprehensive notification management
- Push notifications via Firebase Cloud Messaging
- Local notifications and in-app banners
- Notification history and read status tracking

## Features

### 1. Partner Approval Actions

**For Pending Bookings:**
- **Approve Booking**: Updates status to "approved", sends notification to customer
- **Reject Booking**: Updates status to "rejected", sends notification with optional reason

**Implementation:**
```dart
await OrderService.updateOrderStatus(
  orderId,
  OrderStatus.confirmed,
  'approved',
);

await NotificationService.sendNotification(
  customerId,
  'Booking Approved',
  'Your ride has been accepted. Kindly proceed to make payment.',
  'booking_approved',
  orderId: orderId,
);
```

### 2. Payment Status Tracking

**Automatic Status Updates:**
- When customer makes payment, status automatically changes from "approved" to "ongoing"
- Cloud Function handles the transition and sends notifications

**Cloud Function (`functions/index.js`):**
```javascript
exports.handlePaymentStatusChange = functions.firestore
  .document('orders/{orderId}')
  .onUpdate(async (change, context) => {
    // Check if payment status changed from unpaid to paid
    if (!before.isPaid && after.isPaid && after.status === 'confirmed') {
      // Update to ongoing and send notifications
    }
  });
```

### 3. Ride Management

**For Ongoing Rides:**
- **End Ride**: Updates status to "completed", enables customer review
- Real-time ride status tracking

### 4. Notification System

**Types of Notifications:**
- New booking requests
- Payment received
- Ride status changes
- Booking approvals/rejections

**Notification Channels:**
- Push notifications (Firebase Cloud Messaging)
- Local notifications
- In-app banner notifications
- Notification center with history

### 5. Real-time Updates

**Firestore Streams:**
- Real-time booking status updates
- Live notification counts
- Instant UI updates without manual refresh

## Database Schema

### Orders Collection
```javascript
{
  id: "order_id",
  customerId: "customer_uid",
  hostId: "partner_uid",
  carId: "car_id",
  carData: {
    brand: "Mercedes-Benz",
    model: "S-Class",
    coverImageUrl: "url",
    // ... other car details
  },
  customerName: "John Doe",
  customerPhone: "+1234567890",
  customerEmail: "john@example.com",
  startDate: Timestamp,
  endDate: Timestamp,
  orderType: "fullDay", // dropOff, fullDay, custom
  status: "pending", // pending, confirmed, ongoing, completed, rejected
  totalAmount: 50000.0,
  securityPrice: 10000.0,
  bodyguardPrice: 15000.0,
  pickupLocation: "Airport Terminal 1",
  dropoffLocation: "Downtown Hotel",
  specialInstructions: "Please arrive 15 minutes early",
  createdAt: Timestamp,
  updatedAt: Timestamp,
  rejectionReason: "Car not available on requested date",
  isPaid: false,
  paymentMethod: "card",
  transactionId: "txn_123",
  lastAction: "approved",
  lastActionBy: "partner_uid",
  lastActionAt: Timestamp
}
```

### Notifications Collection
```javascript
{
  id: "notification_id",
  userId: "user_uid",
  title: "New Booking Request",
  message: "You have a new booking request!",
  type: "new_request", // new_request, booking_approved, payment_received, etc.
  orderId: "order_id",
  conversationId: "conversation_id",
  additionalData: {
    // Additional context data
  },
  createdAt: Timestamp,
  isRead: false
}
```

## UI/UX Features

### 1. Color-coded Status Indicators
- **Pending**: Orange
- **Approved**: Blue
- **Paid**: Green
- **Ongoing**: Purple
- **Completed**: Gray
- **Rejected**: Red

### 2. Loading States
- Proper loading indicators during status updates
- Skeleton screens for better perceived performance

### 3. Confirmation Dialogs
- Important actions require confirmation
- Clear messaging about consequences

### 4. Responsive Design
- Works on different screen sizes
- Optimized for mobile devices

## Security & Validation

### 1. Authorization Checks
- Partners can only manage their own bookings
- Customers can only view their own bookings
- Proper Firebase Security Rules implementation

### 2. Data Validation
- Input validation for all forms
- Server-side validation in Cloud Functions
- Error handling and user feedback

### 3. Audit Trail
- All status changes are logged with timestamps
- User actions are tracked for accountability

## Integration Points

### 1. Payment System
- Integrates with existing payment processing
- Automatic status updates on payment confirmation

### 2. Chat System
- Booking-related conversations
- Real-time communication between partners and customers

### 3. Review System
- Customer reviews after completed rides
- Rating system for partners

## Testing

### 1. Unit Tests
- Service layer testing
- Model validation testing

### 2. Integration Tests
- End-to-end booking flow testing
- Notification delivery testing

### 3. User Acceptance Testing
- Partner workflow testing
- Customer experience testing

## Deployment

### 1. Firebase Functions
- Deploy Cloud Functions for payment handling
- Configure Firebase Cloud Messaging

### 2. App Store Deployment
- Update app with new booking management features
- Test on different devices and OS versions

## Future Enhancements

### 1. Advanced Features
- Bulk booking management
- Advanced filtering and search
- Analytics and reporting
- Automated scheduling

### 2. Performance Optimizations
- Caching strategies
- Offline support
- Background sync

### 3. Additional Integrations
- Calendar integration
- GPS tracking
- Driver assignment system

## Troubleshooting

### Common Issues

1. **Notifications not showing**
   - Check Firebase Cloud Messaging configuration
   - Verify notification permissions
   - Check device token registration

2. **Status updates not reflecting**
   - Verify Firestore security rules
   - Check network connectivity
   - Validate user permissions

3. **Payment status not updating**
   - Check Cloud Function deployment
   - Verify payment webhook configuration
   - Check Firestore triggers

### Debug Tools

- Firebase Console for real-time database monitoring
- Cloud Function logs for server-side debugging
- Flutter DevTools for client-side debugging

## Support

For technical support or questions about the booking management system, please refer to the development team or create an issue in the project repository. 