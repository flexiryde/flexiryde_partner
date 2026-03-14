const express = require('express');
const admin = require('firebase-admin');
const axios = require('axios');
const nodemailer = require('nodemailer');
const crypto = require('crypto');

admin.initializeApp();
const db = admin.firestore();
const PAYSTACK_SECRET_KEY = process.env.PAYSTACK_SECRET_KEY || "sk_test_81f8b66160aefece77d2f001cc66c374e7e7b05f";

const app = express();
app.use(express.json());

// Hello World endpoint
app.get('/helloWorld', (req, res) => {
  res.status(200).send('Hello from Firebase 2nd Gen (Cloud Run)!');
});

// Paystack payment initialization
app.post('/initPaystackPayment', async (req, res) => {
  const { amount, email, metadata } = req.body;
  if (!amount || !email) {
    return res.status(400).send({ error: 'Missing required fields: amount, email' });
  }
  try {
    const response = await axios.post(
      'https://api.paystack.co/transaction/initialize',
      {
        amount: amount, // amount in kobo
        email: email,
        metadata: metadata || {},
        currency: 'NGN',
      },
      {
        headers: {
          Authorization: `Bearer ${PAYSTACK_SECRET_KEY}`,
          'Content-Type': 'application/json',
        },
      }
    );
    const { authorization_url, access_code, reference } = response.data.data;
    return res.status(200).send({ authorization_url, access_code, reference });
  } catch (error) {
    console.error('Paystack init error:', error.response ? error.response.data : error.message);
    return res.status(500).send({ error: 'Failed to initialize Paystack payment', details: error.response ? error.response.data : error.message });
  }
});

// Paystack webhook handler
app.post('/handlePaystackWebhook', async (req, res) => {
  try {
    const signature = req.headers['x-paystack-signature'];
    const body = req.body;
    // TODO: Add signature verification here
    const event = body.event;
    const data = body.data;
    console.log(`Processing Paystack webhook: ${event}`);
    switch (event) {
      case 'charge.success':
        // handle successful payment
        break;
      case 'charge.failed':
        // handle failed payment
        break;
      case 'transfer.success':
        // handle successful transfer
        break;
      case 'transfer.failed':
        // handle failed transfer
        break;
      default:
        console.log(`Unhandled webhook event: ${event}`);
    }
    res.status(200).json({ status: 'success' });
  } catch (error) {
    console.error('Error processing webhook:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// Booking/payment status handler
app.post('/handlePaymentStatusChange', async (req, res) => {
  // Example: expects { orderId, before, after }
  try {
    const { orderId, before, after } = req.body;
    if (!before.isPaid && after.isPaid && after.status === 'confirmed') {
      await db.collection('orders').doc(orderId).update({
        status: 'ongoing',
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        lastAction: 'payment_received',
        lastActionAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      // Send notification logic here
    }
    res.status(200).json({ status: 'updated' });
  } catch (error) {
    console.error('Error handling payment status change:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// Scheduled payouts handler
app.post('/processScheduledPayouts', async (req, res) => {
  // Example: expects { partnerId }
  try {
    // Logic for scheduled payouts
    res.status(200).json({ status: 'scheduled payout processed' });
  } catch (error) {
    console.error('Error processing scheduled payouts:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// Subscription expiration check handler
app.post('/checkExpiringSubscriptions', async (req, res) => {
  // Example: expects { partnerId }
  try {
    // Logic for checking expiring subscriptions
    res.status(200).json({ status: 'subscription check complete' });
  } catch (error) {
    console.error('Error checking expiring subscriptions:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// Notification handler
app.post('/sendNotification', async (req, res) => {
  // Example: expects { userId, title, message, type, additionalData }
  try {
    const { userId, title, message, type, additionalData } = req.body;
    await db.collection('notifications').add({
      userId,
      title,
      message,
      type,
      isRead: false,
      timestamp: admin.firestore.FieldValue.serverTimestamp(),
      additionalData: additionalData || {},
    });
    res.status(200).json({ status: 'notification sent' });
  } catch (error) {
    console.error('Error sending notification:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// Export the Express app as a Firebase HTTPS function
const { onRequest, onCall } = require('firebase-functions/v2/https');
const { onDocumentCreated } = require('firebase-functions/v2/firestore');
exports.api = onRequest({ region: 'us-central1', memory: '256MiB', cpu: 0.083, minInstances: 0 }, app);

// ========================================
// Callable Functions: Transaction PIN Management
// ========================================

function hashPin(pin, salt) {
  return crypto.createHash('sha256').update(pin + salt).digest('hex');
}

exports.setTransactionPin = onCall({ region: 'us-central1', memory: '256MiB', cpu: 0.083, minInstances: 0 }, async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new Error('Authentication required');

  const { pin } = request.data;
  if (!pin || pin.length !== 4 || !/^\d{4}$/.test(pin)) {
    throw new Error('PIN must be exactly 4 digits');
  }

  const salt = crypto.randomBytes(16).toString('hex');
  const pinHash = hashPin(pin, salt);

  await db.collection('users').doc(uid).update({
    transactionPinHash: pinHash,
    transactionPinSalt: salt,
    hasTransactionPin: true,
    pinUpdatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  return { success: true };
});

exports.verifyTransactionPin = onCall({ region: 'us-central1', memory: '256MiB', cpu: 0.083, minInstances: 0 }, async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new Error('Authentication required');

  const { pin } = request.data;
  if (!pin) throw new Error('PIN is required');

  const userDoc = await db.collection('users').doc(uid).get();
  const userData = userDoc.data();

  if (!userData || !userData.transactionPinHash || !userData.transactionPinSalt) {
    return { valid: false, error: 'No PIN set' };
  }

  const pinHash = hashPin(pin, userData.transactionPinSalt);
  const valid = pinHash === userData.transactionPinHash;

  return { valid };
});

exports.removeTransactionPin = onCall({ region: 'us-central1', memory: '256MiB', cpu: 0.083, minInstances: 0 }, async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new Error('Authentication required');

  await db.collection('users').doc(uid).update({
    transactionPinHash: admin.firestore.FieldValue.delete(),
    transactionPinSalt: admin.firestore.FieldValue.delete(),
    hasTransactionPin: false,
    pinUpdatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  return { success: true };
});



// ========================================
// Firestore Trigger: Send Email Verification OTP
// ========================================
exports.sendVerificationEmail = onDocumentCreated(
  { document: 'email_verifications/{docId}', region: 'us-central1', memory: '256MiB', cpu: 0.083, minInstances: 0 },
  async (event) => {
    const snap = event.data;
    if (!snap) {
      console.error('No data in event');
      return null;
    }

    const data = snap.data();
    const { email, code } = data;

    if (!email || !code) {
      console.error('Missing email or code in verification document');
      return null;
    }

    // Get Gmail credentials from environment variables (functions/.env)
    const gmailUser = process.env.EMAIL_USER;
    const gmailPass = process.env.EMAIL_PASS;

    if (!gmailUser || !gmailPass) {
      console.error('Email env vars not set. Add EMAIL_USER and EMAIL_PASS to functions/.env');
      return null;
    }

    // Create transporter with Gmail SMTP
    const transporter = nodemailer.createTransport({
      service: 'gmail',
      auth: {
        user: gmailUser,
        pass: gmailPass,
      },
    });

    // Styled HTML email
    const htmlContent = `
      <!DOCTYPE html>
      <html>
      <head>
        <meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
      </head>
      <body style="margin:0; padding:0; background-color:#f4f4f4; font-family:'Inter',Arial,sans-serif;">
        <table width="100%" cellpadding="0" cellspacing="0" style="background-color:#f4f4f4; padding:40px 0;">
          <tr>
            <td align="center">
              <table width="480" cellpadding="0" cellspacing="0" style="background-color:#ffffff; border-radius:16px; overflow:hidden; box-shadow:0 4px 24px rgba(0,0,0,0.08);">
                <!-- Header -->
                <tr>
                  <td style="background-color:#000000; padding:32px 40px; text-align:center;">
                    <h1 style="margin:0; color:#FFD700; font-size:24px; font-weight:700; letter-spacing:1px;">FlexiRyde</h1>
                    <p style="margin:4px 0 0; color:#B3B3B3; font-size:13px;">Partner Platform</p>
                  </td>
                </tr>
                <!-- Body -->
                <tr>
                  <td style="padding:40px;">
                    <h2 style="margin:0 0 8px; color:#1A1A1A; font-size:20px; font-weight:600;">Email Verification</h2>
                    <p style="margin:0 0 24px; color:#6B7280; font-size:14px; line-height:1.6;">
                      Use the code below to verify your email address. This code expires in <strong>10 minutes</strong>.
                    </p>
                    <!-- OTP Code -->
                    <div style="background-color:#F8F9FA; border:2px dashed #E8E8E8; border-radius:12px; padding:24px; text-align:center; margin:0 0 24px;">
                      <span style="font-size:36px; font-weight:700; letter-spacing:8px; color:#1A1A1A;">${code}</span>
                    </div>
                    <p style="margin:0 0 4px; color:#6B7280; font-size:13px; line-height:1.5;">
                      If you didn't request this code, you can safely ignore this email.
                    </p>
                  </td>
                </tr>
                <!-- Footer -->
                <tr>
                  <td style="background-color:#F8F9FA; padding:20px 40px; text-align:center; border-top:1px solid #E8E8E8;">
                    <p style="margin:0; color:#9CA3AF; font-size:11px;">
                      &copy; ${new Date().getFullYear()} FlexiRyde. All rights reserved.
                    </p>
                  </td>
                </tr>
              </table>
            </td>
          </tr>
        </table>
      </body>
      </html>
    `;

    const mailOptions = {
      from: `"FlexiRyde" <${gmailUser}>`,
      to: email,
      subject: `${code} - Your FlexiRyde Verification Code`,
      html: htmlContent,
    };

    try {
      await transporter.sendMail(mailOptions);
      console.log(`Verification email sent to ${email}`);
      await snap.ref.update({ emailSent: true });
    } catch (error) {
      console.error(`Failed to send verification email to ${email}:`, error);
      await snap.ref.update({ emailSent: false, emailError: error.message });
    }

    return null;
  }
);

// ========================================
// Firestore Trigger: Send Wallet Credit Email
// ========================================
exports.sendWalletCreditEmail = onDocumentCreated(
  { document: 'wallet_credit_emails/{docId}', region: 'us-central1', memory: '256MiB', cpu: 0.083, minInstances: 0 },
  async (event) => {
    const snap = event.data;
    if (!snap) {
      console.error('No data in wallet credit email event');
      return null;
    }

    const data = snap.data();
    const { email, amount, message, customerName } = data;

    if (!email || !amount) {
      console.error('Missing email or amount in wallet credit email document');
      return null;
    }

    const gmailUser = process.env.EMAIL_USER;
    const gmailPass = process.env.EMAIL_PASS;

    if (!gmailUser || !gmailPass) {
      console.error('Email env vars not set. Add EMAIL_USER and EMAIL_PASS to functions/.env');
      await snap.ref.update({ emailSent: false, emailError: 'Email credentials not configured' });
      return null;
    }

    const transporter = nodemailer.createTransport({
      service: 'gmail',
      auth: {
        user: gmailUser,
        pass: gmailPass,
      },
    });

    const displayName = customerName || 'Valued Customer';
    const formattedAmount = Number(amount).toLocaleString('en-NG', { minimumFractionDigits: 2 });
    const adminMessage = message || 'Your wallet has been credited by the FlexiRyde support team.';

    const htmlContent = `
      <!DOCTYPE html>
      <html>
      <head>
        <meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
      </head>
      <body style="margin:0; padding:0; background-color:#f4f4f4; font-family:'Inter',Arial,sans-serif;">
        <table width="100%" cellpadding="0" cellspacing="0" style="background-color:#f4f4f4; padding:40px 0;">
          <tr>
            <td align="center">
              <table width="480" cellpadding="0" cellspacing="0" style="background-color:#ffffff; border-radius:16px; overflow:hidden; box-shadow:0 4px 24px rgba(0,0,0,0.08);">
                <!-- Header -->
                <tr>
                  <td style="background-color:#000000; padding:32px 40px; text-align:center;">
                    <h1 style="margin:0; color:#FFD700; font-size:24px; font-weight:700; letter-spacing:1px;">FlexiRyde</h1>
                    <p style="margin:4px 0 0; color:#B3B3B3; font-size:13px;">Wallet Notification</p>
                  </td>
                </tr>
                <!-- Body -->
                <tr>
                  <td style="padding:40px;">
                    <h2 style="margin:0 0 8px; color:#1A1A1A; font-size:20px; font-weight:600;">Wallet Credited</h2>
                    <p style="margin:0 0 24px; color:#6B7280; font-size:14px; line-height:1.6;">
                      Hi ${displayName}, your FlexiRyde wallet has been credited successfully.
                    </p>
                    <!-- Amount -->
                    <div style="background-color:#F0FDF4; border:2px solid #BBF7D0; border-radius:12px; padding:24px; text-align:center; margin:0 0 24px;">
                      <p style="margin:0 0 4px; color:#6B7280; font-size:12px; text-transform:uppercase; letter-spacing:1px;">Amount Credited</p>
                      <span style="font-size:32px; font-weight:700; color:#16A34A;">₦${formattedAmount}</span>
                    </div>
                    <!-- Message -->
                    <div style="background-color:#F8F9FA; border-radius:8px; padding:16px; margin:0 0 24px;">
                      <p style="margin:0 0 4px; color:#6B7280; font-size:12px; font-weight:600; text-transform:uppercase;">Message</p>
                      <p style="margin:0; color:#1A1A1A; font-size:14px; line-height:1.5;">${adminMessage}</p>
                    </div>
                    <p style="margin:0; color:#6B7280; font-size:13px; line-height:1.5;">
                      Open the FlexiRyde app to check your updated wallet balance. If you have any questions, please contact our support team.
                    </p>
                  </td>
                </tr>
                <!-- Footer -->
                <tr>
                  <td style="background-color:#F8F9FA; padding:20px 40px; text-align:center; border-top:1px solid #E8E8E8;">
                    <p style="margin:0; color:#9CA3AF; font-size:11px;">
                      &copy; ${new Date().getFullYear()} FlexiRyde. All rights reserved.
                    </p>
                  </td>
                </tr>
              </table>
            </td>
          </tr>
        </table>
      </body>
      </html>
    `;

    const mailOptions = {
      from: `"FlexiRyde" <${gmailUser}>`,
      to: email,
      subject: `Your FlexiRyde Wallet Has Been Credited — ₦${formattedAmount}`,
      html: htmlContent,
    };

    try {
      await transporter.sendMail(mailOptions);
      console.log(`Wallet credit email sent to ${email} for ₦${formattedAmount}`);
      await snap.ref.update({ emailSent: true });
    } catch (error) {
      console.error(`Failed to send wallet credit email to ${email}:`, error);
      await snap.ref.update({ emailSent: false, emailError: error.message });
    }

    return null;
  }
);

// ========================================
// Firestore Trigger: Send Booking Status Email
// (Ride Started / Ride Completed)
// ========================================
exports.sendBookingStatusEmail = onDocumentCreated(
  { document: 'booking_status_emails/{docId}', region: 'us-central1', memory: '256MiB', cpu: 0.083, minInstances: 0 },
  async (event) => {
    const snap = event.data;
    if (!snap) {
      console.error('No data in booking status email event');
      return null;
    }

    const data = snap.data();
    const {
      email,
      recipientName,
      status,
      bookingId,
      carBrand,
      carModel,
      pickupLocation,
      dropoffLocation,
      startDate,
      endDate,
      totalAmount,
    } = data;

    if (!email || !status) {
      console.error('Missing email or status in booking status email document');
      return null;
    }

    const gmailUser = process.env.EMAIL_USER;
    const gmailPass = process.env.EMAIL_PASS;

    if (!gmailUser || !gmailPass) {
      console.error('Email env vars not set. Add EMAIL_USER and EMAIL_PASS to functions/.env');
      await snap.ref.update({ emailSent: false, emailError: 'Email credentials not configured' });
      return null;
    }

    const transporter = nodemailer.createTransport({
      service: 'gmail',
      auth: { user: gmailUser, pass: gmailPass },
    });

    const displayName = recipientName || 'Valued Customer';
    const vehicle = `${carBrand || ''} ${carModel || ''}`.trim() || 'N/A';
    const pickup = pickupLocation || 'N/A';
    const dropoff = dropoffLocation || 'N/A';
    const formattedAmount = totalAmount
      ? Number(totalAmount).toLocaleString('en-NG', { minimumFractionDigits: 2 })
      : 'N/A';

    let startFormatted = 'N/A';
    let endFormatted = 'N/A';
    try {
      if (startDate) startFormatted = new Date(startDate).toLocaleDateString('en-US', { weekday: 'short', year: 'numeric', month: 'short', day: 'numeric' });
      if (endDate) endFormatted = new Date(endDate).toLocaleDateString('en-US', { weekday: 'short', year: 'numeric', month: 'short', day: 'numeric' });
    } catch (_) { }

    const isOngoing = status === 'ongoing';
    const subject = isOngoing
      ? `Your FlexiRyde Trip Has Started 🚗`
      : `Your FlexiRyde Trip is Complete ✅`;
    const heading = isOngoing ? 'Ride Started!' : 'Ride Completed!';
    const subtitle = isOngoing
      ? `Hi ${displayName}, your ride is now underway. Enjoy the journey!`
      : `Hi ${displayName}, your ride has been completed. Thank you for choosing FlexiRyde!`;
    const statusBadgeBg = isOngoing ? '#FEF9C3' : '#DCFCE7';
    const statusBadgeColor = isOngoing ? '#A16207' : '#15803D';
    const statusBadgeText = isOngoing ? '● In Progress' : '✓ Completed';
    const footerNote = isOngoing
      ? 'You will receive another email when the ride is completed.'
      : 'We hope you had a great experience. See you again soon!';

    const htmlContent = `
      <!DOCTYPE html>
      <html>
      <head>
        <meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
      </head>
      <body style="margin:0; padding:0; background-color:#f4f4f4; font-family:'Inter',Arial,sans-serif;">
        <table width="100%" cellpadding="0" cellspacing="0" style="background-color:#f4f4f4; padding:40px 0;">
          <tr>
            <td align="center">
              <table width="520" cellpadding="0" cellspacing="0" style="background-color:#ffffff; border-radius:16px; overflow:hidden; box-shadow:0 4px 24px rgba(0,0,0,0.08);">
                <!-- Header -->
                <tr>
                  <td style="background-color:#000000; padding:32px 40px; text-align:center;">
                    <h1 style="margin:0; color:#FFD700; font-size:24px; font-weight:700; letter-spacing:1px;">FlexiRyde</h1>
                    <p style="margin:4px 0 0; color:#B3B3B3; font-size:13px;">Trip Update</p>
                  </td>
                </tr>
                <!-- Body -->
                <tr>
                  <td style="padding:40px;">
                    <!-- Status Badge -->
                    <div style="display:inline-block; background-color:${statusBadgeBg}; color:${statusBadgeColor}; padding:6px 16px; border-radius:20px; font-size:13px; font-weight:600; margin-bottom:20px;">
                      ${statusBadgeText}
                    </div>

                    <h2 style="margin:16px 0 8px; color:#1A1A1A; font-size:22px; font-weight:700;">${heading}</h2>
                    <p style="margin:0 0 28px; color:#6B7280; font-size:14px; line-height:1.6;">
                      ${subtitle}
                    </p>

                    <!-- Trip Details Card -->
                    <div style="background-color:#F8F9FA; border-radius:12px; padding:20px; margin:0 0 24px;">
                      <p style="margin:0 0 16px; color:#1A1A1A; font-size:14px; font-weight:700; text-transform:uppercase; letter-spacing:0.5px;">Trip Details</p>
                      
                      <table width="100%" cellpadding="0" cellspacing="0">
                        <tr>
                          <td style="padding:6px 0; color:#6B7280; font-size:13px; width:110px;">Vehicle</td>
                          <td style="padding:6px 0; color:#1A1A1A; font-size:13px; font-weight:600;">${vehicle}</td>
                        </tr>
                        <tr>
                          <td style="padding:6px 0; color:#6B7280; font-size:13px;">Pickup</td>
                          <td style="padding:6px 0; color:#1A1A1A; font-size:13px; font-weight:500;">${pickup}</td>
                        </tr>
                        <tr>
                          <td style="padding:6px 0; color:#6B7280; font-size:13px;">Drop-off</td>
                          <td style="padding:6px 0; color:#1A1A1A; font-size:13px; font-weight:500;">${dropoff}</td>
                        </tr>
                        <tr>
                          <td style="padding:6px 0; color:#6B7280; font-size:13px;">Start Date</td>
                          <td style="padding:6px 0; color:#1A1A1A; font-size:13px; font-weight:500;">${startFormatted}</td>
                        </tr>
                        <tr>
                          <td style="padding:6px 0; color:#6B7280; font-size:13px;">End Date</td>
                          <td style="padding:6px 0; color:#1A1A1A; font-size:13px; font-weight:500;">${endFormatted}</td>
                        </tr>
                      </table>
                    </div>

                    <!-- Amount -->
                    <div style="background-color:${isOngoing ? '#FFFBEB' : '#F0FDF4'}; border:1px solid ${isOngoing ? '#FDE68A' : '#BBF7D0'}; border-radius:12px; padding:20px; text-align:center; margin:0 0 24px;">
                      <p style="margin:0 0 4px; color:#6B7280; font-size:12px; text-transform:uppercase; letter-spacing:1px;">Total Amount</p>
                      <span style="font-size:28px; font-weight:700; color:${isOngoing ? '#A16207' : '#16A34A'};">₦${formattedAmount}</span>
                    </div>

                    <p style="margin:0; color:#6B7280; font-size:13px; line-height:1.5;">
                      ${footerNote}
                    </p>
                  </td>
                </tr>
                <!-- Booking ID -->
                <tr>
                  <td style="padding:0 40px 20px;">
                    <p style="margin:0; color:#9CA3AF; font-size:11px;">Booking ID: ${bookingId || 'N/A'}</p>
                  </td>
                </tr>
                <!-- Footer -->
                <tr>
                  <td style="background-color:#F8F9FA; padding:20px 40px; text-align:center; border-top:1px solid #E8E8E8;">
                    <p style="margin:0; color:#9CA3AF; font-size:11px;">
                      &copy; ${new Date().getFullYear()} FlexiRyde. All rights reserved.
                    </p>
                  </td>
                </tr>
              </table>
            </td>
          </tr>
        </table>
      </body>
      </html>
    `;

    const mailOptions = {
      from: `"FlexiRyde" <${gmailUser}>`,
      to: email,
      subject: subject,
      html: htmlContent,
    };

    try {
      await transporter.sendMail(mailOptions);
      console.log(`Booking status email (${status}) sent to ${email} for booking ${bookingId}`);
      await snap.ref.update({ emailSent: true });
    } catch (error) {
      console.error(`Failed to send booking status email to ${email}:`, error);
      await snap.ref.update({ emailSent: false, emailError: error.message });
    }

    return null;
  }
);


// ========================================
// Export Partner Email Functions
// ========================================
const partnerEmailFunctions = require('./partner_email_functions');
exports.onPartnerBookingStatusChange = partnerEmailFunctions.onPartnerBookingStatusChange;
exports.onNewPartnerBooking = partnerEmailFunctions.onNewPartnerBooking;
exports.sendVerificationSubmittedEmail = partnerEmailFunctions.sendVerificationSubmittedEmail;
exports.sendVerificationApprovedEmail = partnerEmailFunctions.sendVerificationApprovedEmail;
exports.sendDriverSubmittedEmail = partnerEmailFunctions.sendDriverSubmittedEmail;
exports.sendDriverApprovedEmail = partnerEmailFunctions.sendDriverApprovedEmail;
exports.sendWithdrawalRequestedEmail = partnerEmailFunctions.sendWithdrawalRequestedEmail;
exports.sendPayoutCompletedEmail = partnerEmailFunctions.sendPayoutCompletedEmail;
