// The Cloud Functions for Firebase SDK to create Cloud Functions and set up triggers.
const functions = require("firebase-functions");

// The Firebase Admin SDK to access Firestore.
const admin = require("firebase-admin");
admin.initializeApp();

const db = admin.firestore();

/**
 * Cloud Function that triggers when a new user is created.
 * It automatically creates a "Welcome" notification for that user.
 */
exports.sendWelcomeNotification = functions.auth.user().onCreate((user) => {
  // This is the data for the new notification document.
  const notificationData = {
    // The 'userId' field links this notification to the new user.
    userId: user.uid,
    title: "Welcome to Elites Chauffeur!",
    message: "We're thrilled to have you. Add your first car to get started.",
    isRead: false,
    // We use the server's timestamp for accuracy.
    timestamp: admin.firestore.FieldValue.serverTimestamp(),
  };

  // Log the action to the console for debugging.
  console.log(`Sending welcome notification to new user: ${user.uid}`);

  // Get a reference to the 'notifications' collection in Firestore
  // and add a new document with the notification data.
  return admin.firestore().collection("notifications").add(notificationData);
});

/**
 * Cloud Function that triggers when a new order is created.
 * It automatically creates a conversation between the partner and customer.
 */
exports.createConversationOnOrder = functions.firestore
  .document('orders/{orderId}')
  .onCreate(async (snap, context) => {
    const orderData = snap.data();
    const orderId = context.params.orderId;
    
    try {
      const db = admin.firestore();
      
      // Get customer and partner data
      const customerId = orderData.customerId;
      const hostId = orderData.hostId;
      
      if (!customerId || !hostId) {
        console.log('Missing customerId or hostId in order data');
        return null;
      }
      
      // Get customer details
      const customerDoc = await db.collection('customers').doc(customerId).get();
      const customerData = customerDoc.exists ? customerDoc.data() : {};
      
      // Get partner details
      const partnerDoc = await db.collection('partners').doc(hostId).get();
      const partnerData = partnerDoc.exists ? partnerDoc.data() : {};
      
      // Create conversation data
      const conversationData = {
        orderId: orderId,
        participants: [customerId, hostId],
        participantsData: {
          [customerId]: {
            name: customerData.firstName ? `${customerData.firstName} ${customerData.lastName || ''}`.trim() : 'Customer',
            avatarUrl: customerData.avatarUrl || '',
            type: 'customer'
          },
          [hostId]: {
            name: partnerData.firstName ? `${partnerData.firstName} ${partnerData.lastName || ''}`.trim() : 'Partner',
            avatarUrl: partnerData.avatarUrl || '',
            type: 'partner'
          }
        },
        carData: orderData.carData || {},
        lastMessage: 'Booking confirmed! You can now chat with your partner.',
        lastMessageTimestamp: admin.firestore.FieldValue.serverTimestamp(),
        unreadCount: {
          [customerId]: 0,
          [hostId]: 0
        },
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        status: 'active'
      };
      
      // Create the conversation
      const conversationRef = await db.collection('conversations').add(conversationData);
      
      // Add initial system message
      await conversationRef.collection('messages').add({
        text: 'Booking confirmed! You can now chat with your partner.',
        senderId: 'system',
        timestamp: admin.firestore.FieldValue.serverTimestamp(),
        type: 'system'
      });
      
      console.log(`Created conversation ${conversationRef.id} for order ${orderId}`);
      
      // Create notifications for both parties
      const notificationData = {
        title: 'New Booking',
        message: `A new conversation has been created for your booking.`,
        isRead: false,
        timestamp: admin.firestore.FieldValue.serverTimestamp(),
        type: 'conversation_created',
        conversationId: conversationRef.id,
        orderId: orderId
      };
      
      // Send notification to partner
      await db.collection('notifications').add({
        ...notificationData,
        userId: hostId,
        message: `New booking from ${customerData.firstName || 'Customer'}. Chat available.`
      });
      
      // Send notification to customer
      await db.collection('notifications').add({
        ...notificationData,
        userId: customerId,
        message: `Booking confirmed! You can now chat with your partner.`
      });
      
      return conversationRef;
      
    } catch (error) {
      console.error('Error creating conversation:', error);
      throw error;
    }
  });

/**
 * Cloud Function that updates unread counts when a message is sent
 */
exports.updateUnreadCount = functions.firestore
  .document('conversations/{conversationId}/messages/{messageId}')
  .onCreate(async (snap, context) => {
    const messageData = snap.data();
    const conversationId = context.params.conversationId;
    
    try {
      const db = admin.firestore();
      const conversationRef = db.collection('conversations').doc(conversationId);
      
      // Get conversation data
      const conversationDoc = await conversationRef.get();
      if (!conversationDoc.exists) return null;
      
      const conversationData = conversationDoc.data();
      const participants = conversationData.participants || [];
      const senderId = messageData.senderId;
      
      // Update unread count for all participants except sender
      const unreadCount = { ...conversationData.unreadCount };
      participants.forEach(participantId => {
        if (participantId !== senderId) {
          unreadCount[participantId] = (unreadCount[participantId] || 0) + 1;
        }
      });
      
      // Update conversation document
      await conversationRef.update({
        unreadCount: unreadCount,
        lastMessage: messageData.text,
        lastMessageTimestamp: messageData.timestamp
      });
      
      return null;
      
    } catch (error) {
      console.error('Error updating unread count:', error);
      throw error;
    }
  });

// Handle payment status changes and update order status
exports.handlePaymentStatusChange = functions.firestore
  .document('orders/{orderId}')
  .onUpdate(async (change, context) => {
    const orderId = context.params.orderId;
    const before = change.before.data();
    const after = change.after.data();
    
    // Check if payment status changed from unpaid to paid
    if (!before.isPaid && after.isPaid && after.status === 'confirmed') {
      try {
        // Update order status to ongoing
        await db.collection('orders').doc(orderId).update({
          status: 'ongoing',
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
          lastAction: 'payment_received',
          lastActionAt: admin.firestore.FieldValue.serverTimestamp(),
        });

        // Send notification to partner
        const partnerId = after.hostId;
        await db.collection('notifications').add({
          userId: partnerId,
          title: 'Payment Received',
          message: `Payment of ₦${after.totalAmount.toFixed(0)} has been received. Ride is now active.`,
          type: 'payment_received',
          orderId: orderId,
          createdAt: admin.firestore.FieldValue.serverTimestamp(),
          isRead: false,
        });

        // Send notification to customer
        const customerId = after.customerId;
        await db.collection('notifications').add({
          userId: customerId,
          title: 'Ride Started',
          message: 'Your payment has been confirmed. Your ride is now active!',
          type: 'ride_started',
          orderId: orderId,
          createdAt: admin.firestore.FieldValue.serverTimestamp(),
          isRead: false,
        });

        console.log(`Order ${orderId} status updated to ongoing after payment`);
      } catch (error) {
        console.error(`Error updating order status for ${orderId}:`, error);
      }
    }
  });

// Handle push notifications
exports.sendPushNotification = functions.firestore
  .document('pushNotifications/{notificationId}')
  .onCreate(async (snap, context) => {
    const notificationData = snap.data();
    
    try {
      const message = {
        token: notificationData.token,
        notification: {
          title: notificationData.title,
          body: notificationData.message,
        },
        data: {
          type: notificationData.type,
          orderId: notificationData.data?.orderId || '',
          ...notificationData.data,
        },
        android: {
          notification: {
            channelId: 'partner_channel',
            priority: 'high',
            defaultSound: true,
            defaultVibrateTimings: true,
          },
        },
        apns: {
          payload: {
            aps: {
              sound: 'default',
              badge: 1,
            },
          },
        },
      };

      const response = await admin.messaging().send(message);
      console.log('Successfully sent message:', response);
      
      // Clean up the notification document
      await snap.ref.delete();
    } catch (error) {
      console.error('Error sending push notification:', error);
    }
  });
