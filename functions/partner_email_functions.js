const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { onDocumentUpdated, onDocumentCreated } = require('firebase-functions/v2/firestore');
const { logger } = require('firebase-functions');
const admin = require('firebase-admin');

// Lazily initialize Firestore
let _db;
function getDb() {
    if (!_db) _db = admin.firestore();
    return _db;
}
const db = new Proxy({}, {
    get(_t, prop) { return getDb()[prop]; },
});

// ==================== SHARED EMAIL HELPERS ====================

const COMMISSION_RATE = 0.15; // 15% platform commission

/**
 * Sends a branded partner email via Resend.
 * All partner emails share the same header/footer shell.
 */
async function sendPartnerEmail(email, subject, bodyHtml) {
    try {
        const { Resend } = require('resend');
        const resend = new Resend(process.env.RESEND_API_KEY);

        const year = new Date().getFullYear();

        const html = `
      <!DOCTYPE html>
      <html lang="en">
      <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>${subject}</title>
        <style>
          body { margin: 0; padding: 0; font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; background-color: #f4f5f7; -webkit-font-smoothing: antialiased; }
          .wrapper { max-width: 600px; margin: 0 auto; background: #ffffff; border-radius: 0 0 12px 12px; overflow: hidden; box-shadow: 0 4px 24px rgba(0,0,0,0.08); }
          .header { background: linear-gradient(135deg, #1A1A1A 0%, #2D2D2D 50%, #1A1A1A 100%); padding: 36px 30px; text-align: center; }
          .header-logo { color: #FFD700; margin: 0; font-size: 28px; font-weight: 800; letter-spacing: 1px; }
          .header-sub { color: rgba(255,255,255,0.7); margin: 8px 0 0 0; font-size: 13px; letter-spacing: 0.5px; }
          .gold-bar { height: 4px; background: linear-gradient(90deg, #D4AF37 0%, #FFD700 50%, #D4AF37 100%); }
          .content { padding: 36px 30px; }
          .greeting { color: #1A1A1A; font-size: 22px; font-weight: 700; margin: 0 0 6px; }
          .subtitle { color: #6B7280; font-size: 15px; line-height: 1.6; margin: 0 0 28px; }
          .info-card { background: #F9FAFB; border: 1px solid #E5E7EB; border-radius: 12px; padding: 20px; margin: 20px 0; }
          .info-card h3 { color: #1A1A1A; font-size: 13px; font-weight: 700; text-transform: uppercase; letter-spacing: 0.8px; margin: 0 0 16px; }
          .info-row { display: flex; justify-content: space-between; align-items: center; padding: 10px 0; border-bottom: 1px solid #F3F4F6; }
          .info-row:last-child { border-bottom: none; padding-bottom: 0; }
          .info-label { color: #6B7280; font-size: 13px; }
          .info-value { color: #1A1A1A; font-size: 13px; font-weight: 600; text-align: right; max-width: 60%; }
          .amount-highlight { background: linear-gradient(135deg, #1A1A1A 0%, #2D2D2D 100%); border-radius: 12px; padding: 24px; text-align: center; margin: 24px 0; }
          .amount-label { color: rgba(255,255,255,0.6); font-size: 11px; text-transform: uppercase; letter-spacing: 1.5px; margin: 0 0 6px; }
          .amount-value { color: #FFD700; font-size: 32px; font-weight: 800; margin: 0; }
          .steps-card { background: #FFFBEB; border: 1px solid #FDE68A; border-radius: 12px; padding: 20px; margin: 24px 0; }
          .steps-card h3 { color: #92400E; font-size: 14px; font-weight: 700; margin: 0 0 16px; }
          .steps-card ol { margin: 0; padding: 0 0 0 20px; }
          .steps-card li { color: #78350F; font-size: 13px; line-height: 1.8; margin-bottom: 4px; }
          .steps-card li strong { color: #92400E; }
          .cta-btn { display: inline-block; background: linear-gradient(135deg, #D4AF37 0%, #B8941F 100%); color: #1A1A1A; font-weight: 700; font-size: 14px; padding: 14px 32px; border-radius: 8px; text-decoration: none; margin: 24px 0; text-align: center; }
          .status-badge { display: inline-block; padding: 6px 16px; border-radius: 20px; font-size: 12px; font-weight: 700; text-transform: uppercase; letter-spacing: 0.5px; }
          .badge-pending { background: #FEF3C7; color: #92400E; }
          .badge-confirmed { background: #D1FAE5; color: #065F46; }
          .badge-ongoing { background: #DBEAFE; color: #1E40AF; }
          .badge-completed { background: #D1FAE5; color: #065F46; }
          .success-box { background: #D1FAE5; border: 1px solid #A7F3D0; border-radius: 12px; padding: 24px; text-align: center; margin: 24px 0; }
          .success-icon { font-size: 48px; margin: 0 0 12px; }
          .success-title { color: #065F46; font-size: 18px; font-weight: 700; margin: 0 0 6px; }
          .success-text { color: #047857; font-size: 13px; margin: 0; }
          .warning-box { background: #FEF3C7; border: 1px solid #FDE68A; border-radius: 12px; padding: 20px; text-align: center; margin: 20px 0; }
          .warning-box p { color: #92400E; font-size: 13px; margin: 0; font-weight: 500; }
          .help-box { background: #F0F9FF; border: 1px solid #BAE6FD; border-radius: 12px; padding: 16px; margin: 24px 0; }
          .help-box h4 { color: #0C4A6E; font-size: 13px; font-weight: 700; margin: 0 0 8px; }
          .help-box p { color: #0369A1; font-size: 12px; margin: 0; line-height: 1.6; }
          .help-box a { color: #0369A1; }
          .footer { background: #1A1A1A; padding: 30px; text-align: center; }
          .footer-links { margin: 0 0 16px; }
          .footer-links a { color: #D4AF37; text-decoration: none; margin: 0 8px; font-size: 12px; font-weight: 600; }
          .footer p { color: rgba(255,255,255,0.5); font-size: 11px; margin: 4px 0; }
          .divider { height: 1px; background: #E5E7EB; margin: 24px 0; }
          @media (max-width: 600px) {
            .header, .content, .footer { padding: 24px 20px; }
            .info-row { flex-direction: column; align-items: flex-start; }
            .info-value { text-align: left; margin-top: 4px; max-width: 100%; }
            .amount-value { font-size: 26px; }
          }
        </style>
      </head>
      <body>
        <div class="wrapper">
          <div class="header">
            <h1 class="header-logo">FlexiRyde Partner</h1>
            <p class="header-sub">Your Business, Our Platform</p>
          </div>
          <div class="gold-bar"></div>
          <div class="content">
            ${bodyHtml}
          </div>
          <div class="help-box" style="margin: 0 30px 24px;">
            <h4>📞 Need Help?</h4>
            <p>
              📧 <a href="mailto:support@flexiryde.com">support@flexiryde.com</a><br>
              💬 WhatsApp: <a href="https://wa.me/+2349157599830">+234 915 759 9830</a>
            </p>
          </div>
          <div class="footer">
            <div class="footer-links">
              <a href="https://www.facebook.com/flexiryde">Facebook</a>
              <a href="https://x.com/flexiryde">X</a>
              <a href="https://www.instagram.com/flexiryde/">Instagram</a>
              <a href="https://wa.me/+2349157599830">WhatsApp</a>
            </div>
            <p><strong style="color: rgba(255,255,255,0.8);">FlexiRyde Technologies Ltd</strong></p>
            <p>© ${year} FlexiRyde Technologies Ltd. All rights reserved.</p>
            <p>This is an automated message. Please do not reply to this email.</p>
          </div>
        </div>
      </body>
      </html>
    `;

        const { data, error } = await resend.emails.send({
            from: 'FlexiRyde Technologies Ltd <noreply@flexiryde.com>',
            to: [email],
            subject,
            html,
        });

        if (error) {
            throw new Error(`Resend error: ${error.message}`);
        }

        logger.info(`✅ Partner email sent to ${email} — Subject: "${subject}" — ID: ${data?.id}`);
        return true;
    } catch (error) {
        logger.error(`❌ Failed to send partner email to ${email}:`, error);
        console.log(`\n📧 ===== PARTNER EMAIL (FALLBACK) =====`);
        console.log(`📧 To: ${email}`);
        console.log(`📝 Subject: ${subject}`);
        console.log(`❌ Error: ${error.message}`);
        console.log(`📧 ======================================\n`);
        return false;
    }
}

/** Fetch partner data from Firestore */
async function getPartnerData(partnerId) {
    const doc = await db.collection('partners').doc(partnerId).get();
    if (!doc.exists) return null;
    return { id: doc.id, ...doc.data() };
}

/** Format a Firestore Timestamp or JS Date to readable string */
function formatDate(dateValue) {
    try {
        let date;
        if (dateValue && dateValue._seconds) {
            date = new Date(dateValue._seconds * 1000);
        } else if (dateValue && dateValue.seconds) {
            date = new Date(dateValue.seconds * 1000);
        } else if (dateValue instanceof Date) {
            date = dateValue;
        } else if (typeof dateValue === 'string') {
            date = new Date(dateValue);
        } else {
            return 'N/A';
        }
        return date.toLocaleDateString('en-US', {
            weekday: 'short',
            year: 'numeric',
            month: 'short',
            day: 'numeric',
        });
    } catch (_) {
        return 'N/A';
    }
}

/** Format currency */
function formatAmount(amount) {
    if (!amount && amount !== 0) return 'N/A';
    return `₦${Number(amount).toLocaleString('en-NG', { minimumFractionDigits: 2, maximumFractionDigits: 2 })}`;
}

/** Get partner display name */
function getPartnerName(partnerData) {
    if (!partnerData) return 'Partner';
    if (partnerData.accountType === 'company' && partnerData.companyName) {
        return partnerData.companyName;
    }
    const first = partnerData.firstName || '';
    const last = partnerData.lastName || '';
    return (first + ' ' + last).trim() || 'Partner';
}

// ==================== EMAIL #1: NEW BOOKING REQUEST (Pending) ====================

function buildNewBookingEmail(partnerName, bookingData, bookingId) {
    const carName = `${bookingData.carData?.brand || ''} ${bookingData.carData?.model || ''}`.trim() || 'Vehicle';
    const carYear = bookingData.carData?.year || '';
    const startDate = formatDate(bookingData.startDate);
    const endDate = formatDate(bookingData.endDate);
    const pickupTime = bookingData.pickupTime || 'Not specified';
    const pickup = bookingData.pickupLocation || 'Not specified';
    const dropoff = bookingData.dropoffLocation || 'Not specified';
    const bookingType = bookingData.bookingType || 'N/A';
    const amount = formatAmount(bookingData.totalAmount);
    const customerName = bookingData.customerName || 'Customer';
    const refId = bookingId.substring(0, 8).toUpperCase();

    return `
    <h2 class="greeting">New Booking Request 📋</h2>
    <p class="subtitle">Hi ${partnerName}, you have received a new booking request from a customer. Please review the details below and respond promptly.</p>

    <span class="status-badge badge-pending">⏳ Pending Review</span>

    <div class="info-card">
      <h3>📋 Booking Details</h3>
      <div class="info-row">
        <span class="info-label">Reference</span>
        <span class="info-value">#${refId}</span>
      </div>
      <div class="info-row">
        <span class="info-label">Customer</span>
        <span class="info-value">${customerName}</span>
      </div>
      <div class="info-row">
        <span class="info-label">Vehicle</span>
        <span class="info-value">${carName} ${carYear}</span>
      </div>
      <div class="info-row">
        <span class="info-label">Booking Type</span>
        <span class="info-value" style="text-transform: capitalize;">${bookingType}</span>
      </div>
      <div class="info-row">
        <span class="info-label">Start Date</span>
        <span class="info-value">${startDate}</span>
      </div>
      <div class="info-row">
        <span class="info-label">End Date</span>
        <span class="info-value">${endDate}</span>
      </div>
      <div class="info-row">
        <span class="info-label">Pickup Time</span>
        <span class="info-value">${pickupTime}</span>
      </div>
      <div class="info-row">
        <span class="info-label">Pickup Location</span>
        <span class="info-value">${pickup}</span>
      </div>
      <div class="info-row">
        <span class="info-label">Drop-off Location</span>
        <span class="info-value">${dropoff}</span>
      </div>
    </div>

    <div class="amount-highlight">
      <p class="amount-label">Total Booking Amount</p>
      <p class="amount-value">${amount}</p>
    </div>

    <div class="steps-card">
      <h3>📌 What to Do Next</h3>
      <ol>
        <li><strong>Open FlexiRyde Partner App</strong> — Launch the app on your device</li>
        <li><strong>Navigate to Orders</strong> — Go to the booking Orders screen</li>
        <li><strong>Check Vehicle Availability</strong> — Confirm your <strong>${carName}</strong> is available for <strong>${startDate}</strong> to <strong>${endDate}</strong></li>
        <li><strong>Accept or Reject</strong> — Tap the booking and choose to accept or reject it</li>
      </ol>
    </div>

    <div class="warning-box">
      <p>⏰ <strong>Please respond within 24 hours</strong> to avoid the booking expiring automatically.</p>
    </div>

    <div style="text-align: center;">
      <a href="https://flexiryde.com" class="cta-btn">Open FlexiRyde Partner →</a>
    </div>
  `;
}

// ==================== EMAIL #2: PAYMENT RECEIVED & WALLET FUNDED (Confirmed) ====================

function buildPaymentReceivedEmail(partnerName, bookingData, bookingId) {
    const carName = `${bookingData.carData?.brand || ''} ${bookingData.carData?.model || ''}`.trim() || 'Vehicle';
    const startDate = formatDate(bookingData.startDate);
    const endDate = formatDate(bookingData.endDate);
    const customerName = bookingData.customerName || 'Customer';
    const totalAmount = bookingData.totalAmount || 0;
    const commission = totalAmount * COMMISSION_RATE;
    const earnings = totalAmount - commission;
    const refId = bookingId.substring(0, 8).toUpperCase();

    return `
    <h2 class="greeting">Payment Received 💰</h2>
    <p class="subtitle">Hi ${partnerName}, great news! A customer has completed payment for their booking. The earnings have been credited to your FlexiRyde wallet.</p>

    <span class="status-badge badge-confirmed">✓ Booking Confirmed</span>

    <div class="success-box">
      <div class="success-icon">🎉</div>
      <p class="success-title">Wallet Funded Successfully</p>
      <p class="success-text">Your FlexiRyde Partner wallet has been credited</p>
    </div>

    <div class="info-card">
      <h3>💳 Payment Breakdown</h3>
      <div class="info-row">
        <span class="info-label">Booking Reference</span>
        <span class="info-value">#${refId}</span>
      </div>
      <div class="info-row">
        <span class="info-label">Customer</span>
        <span class="info-value">${customerName}</span>
      </div>
      <div class="info-row">
        <span class="info-label">Vehicle</span>
        <span class="info-value">${carName}</span>
      </div>
      <div class="info-row">
        <span class="info-label">Trip Dates</span>
        <span class="info-value">${startDate} — ${endDate}</span>
      </div>
      <div class="info-row">
        <span class="info-label">Total Amount Paid</span>
        <span class="info-value">${formatAmount(totalAmount)}</span>
      </div>
      <div class="info-row">
        <span class="info-label">Platform Commission (15%)</span>
        <span class="info-value" style="color: #EF4444;">-${formatAmount(commission)}</span>
      </div>
      <div class="info-row">
        <span class="info-label"><strong>Your Earnings</strong></span>
        <span class="info-value" style="color: #059669; font-size: 16px;"><strong>${formatAmount(earnings)}</strong></span>
      </div>
    </div>

    <div class="amount-highlight">
      <p class="amount-label">Net Earnings Credited to Wallet</p>
      <p class="amount-value">${formatAmount(earnings)}</p>
    </div>

    <div class="steps-card">
      <h3>📌 What to Do Next</h3>
      <ol>
        <li><strong>Open FlexiRyde Partner App</strong> — Launch the app on your device</li>
        <li><strong>Go to Orders</strong> — Navigate to the Orders screen</li>
        <li><strong>Find the Confirmed Booking</strong> — Look for booking #${refId} under the "Confirmed" tab</li>
        <li><strong>Assign a Driver</strong> — Tap the booking and press the <strong>"Assign Driver"</strong> button to assign a chauffeur</li>
        <li><strong>Prepare the Vehicle</strong> — Ensure the ${carName} is clean, fueled, and ready for the trip</li>
      </ol>
    </div>

    <div style="text-align: center;">
      <a href="https://flexiryde.com" class="cta-btn">Assign Driver Now →</a>
    </div>
  `;
}

// ==================== EMAIL #3: RIDE STARTED (Ongoing) ====================

function buildRideStartedEmail(partnerName, bookingData, bookingId) {
    const carName = `${bookingData.carData?.brand || ''} ${bookingData.carData?.model || ''}`.trim() || 'Vehicle';
    const startDate = formatDate(bookingData.startDate);
    const endDate = formatDate(bookingData.endDate);
    const customerName = bookingData.customerName || 'Customer';
    const pickup = bookingData.pickupLocation || 'Not specified';
    const refId = bookingId.substring(0, 8).toUpperCase();

    return `
    <h2 class="greeting">Ride Started 🚗</h2>
    <p class="subtitle">Hi ${partnerName}, the driver has started the ride for booking #${refId}. The booking status is now <strong>"Ongoing"</strong>.</p>

    <span class="status-badge badge-ongoing">● Ride In Progress</span>

    <div class="info-card">
      <h3>🚗 Active Trip Details</h3>
      <div class="info-row">
        <span class="info-label">Booking Reference</span>
        <span class="info-value">#${refId}</span>
      </div>
      <div class="info-row">
        <span class="info-label">Customer</span>
        <span class="info-value">${customerName}</span>
      </div>
      <div class="info-row">
        <span class="info-label">Vehicle</span>
        <span class="info-value">${carName}</span>
      </div>
      <div class="info-row">
        <span class="info-label">Trip Dates</span>
        <span class="info-value">${startDate} — ${endDate}</span>
      </div>
      <div class="info-row">
        <span class="info-label">Pickup Location</span>
        <span class="info-value">${pickup}</span>
      </div>
      <div class="info-row">
        <span class="info-label">Total Amount</span>
        <span class="info-value" style="color: #D4AF37; font-weight: 700;">${formatAmount(bookingData.totalAmount)}</span>
      </div>
    </div>

    <p style="color: #6B7280; font-size: 13px; line-height: 1.6; margin: 20px 0;">
      Your customer is now enjoying their ride. You will receive another notification once the trip is completed. If you have any concerns, please contact the driver or our support team.
    </p>

    <div style="text-align: center;">
      <a href="https://flexiryde.com" class="cta-btn">View in App →</a>
    </div>
  `;
}

// ==================== EMAIL #4: RIDE COMPLETED ====================

function buildRideCompletedEmail(partnerName, bookingData, bookingId) {
    const carName = `${bookingData.carData?.brand || ''} ${bookingData.carData?.model || ''}`.trim() || 'Vehicle';
    const startDate = formatDate(bookingData.startDate);
    const endDate = formatDate(bookingData.endDate);
    const customerName = bookingData.customerName || 'Customer';
    const totalAmount = bookingData.totalAmount || 0;
    const earnings = totalAmount - (totalAmount * COMMISSION_RATE);
    const refId = bookingId.substring(0, 8).toUpperCase();

    return `
    <h2 class="greeting">Ride Completed ✅</h2>
    <p class="subtitle">Hi ${partnerName}, the ride for booking #${refId} has been successfully completed. Here's a summary of the trip.</p>

    <span class="status-badge badge-completed">✓ Completed</span>

    <div class="success-box">
      <div class="success-icon">✅</div>
      <p class="success-title">Trip Completed Successfully</p>
      <p class="success-text">The driver has ended the ride and the booking is now marked as completed.</p>
    </div>

    <div class="info-card">
      <h3>📋 Trip Summary</h3>
      <div class="info-row">
        <span class="info-label">Booking Reference</span>
        <span class="info-value">#${refId}</span>
      </div>
      <div class="info-row">
        <span class="info-label">Customer</span>
        <span class="info-value">${customerName}</span>
      </div>
      <div class="info-row">
        <span class="info-label">Vehicle</span>
        <span class="info-value">${carName}</span>
      </div>
      <div class="info-row">
        <span class="info-label">Trip Dates</span>
        <span class="info-value">${startDate} — ${endDate}</span>
      </div>
      <div class="info-row">
        <span class="info-label">Your Earnings</span>
        <span class="info-value" style="color: #059669; font-weight: 700;">${formatAmount(earnings)}</span>
      </div>
    </div>

    <div class="amount-highlight">
      <p class="amount-label">Earnings for this Trip</p>
      <p class="amount-value">${formatAmount(earnings)}</p>
    </div>

    <p style="color: #6B7280; font-size: 13px; line-height: 1.6; margin: 20px 0;">
      Your earnings are safely in your FlexiRyde wallet. You can request a withdrawal anytime from the Wallet section in your partner app. Thank you for providing an excellent service!
    </p>

    <div style="text-align: center;">
      <a href="https://flexiryde.com" class="cta-btn">View Wallet →</a>
    </div>
  `;
}

// ==================== EMAIL #5: VERIFICATION BADGE SUBMITTED ====================

function buildVerificationSubmittedEmail(partnerName) {
    return `
    <h2 class="greeting">Application Received ✉️</h2>
    <p class="subtitle">Hi ${partnerName}, thank you for submitting your application for a Verification Badge. We appreciate your commitment to building trust on our platform.</p>

    <div class="success-box">
      <div class="success-icon">📋</div>
      <p class="success-title">Application Under Review</p>
      <p class="success-text">Our team has received your verification documents</p>
    </div>

    <div class="info-card">
      <h3>⏱️ What Happens Next</h3>
      <div class="info-row">
        <span class="info-label">Review Period</span>
        <span class="info-value">Within 48 hours</span>
      </div>
      <div class="info-row">
        <span class="info-label">Notification</span>
        <span class="info-value">Via email & in-app</span>
      </div>
      <div class="info-row">
        <span class="info-label">Current Status</span>
        <span class="info-value"><span class="status-badge badge-pending" style="font-size: 10px;">Pending Review</span></span>
      </div>
    </div>

    <p style="color: #6B7280; font-size: 13px; line-height: 1.6; margin: 20px 0;">
      Our verification team will carefully review your submitted documents and information. You'll receive an email notification once a decision has been made. Verified partners enjoy increased visibility and customer trust.
    </p>

    <div class="warning-box">
      <p>📩 <strong>You'll receive an email once your application is approved — typically within 48 hours.</strong></p>
    </div>
  `;
}

// ==================== EMAIL #6: VERIFICATION BADGE APPROVED ====================

function buildVerificationApprovedEmail(partnerName) {
    return `
    <h2 class="greeting">Congratulations! 🎉</h2>
    <p class="subtitle">Hi ${partnerName}, we're thrilled to inform you that your Verification Badge application has been <strong>approved</strong>!</p>

    <div class="success-box">
      <div class="success-icon">🏆</div>
      <p class="success-title">Verification Badge Activated!</p>
      <p class="success-text">Your profile now displays the verified partner badge</p>
    </div>

    <div class="info-card">
      <h3>✨ What This Means for You</h3>
      <div class="info-row">
        <span class="info-label">Verified Badge</span>
        <span class="info-value">✅ Active on your profile</span>
      </div>
      <div class="info-row">
        <span class="info-label">Customer Trust</span>
        <span class="info-value">⬆️ Increased visibility</span>
      </div>
      <div class="info-row">
        <span class="info-label">Booking Priority</span>
        <span class="info-value">⭐ Higher in search results</span>
      </div>
    </div>

    <p style="color: #6B7280; font-size: 13px; line-height: 1.6; margin: 20px 0;">
      Your hard work and professionalism have paid off. The verification badge is now visible on your partner profile, giving customers more confidence in booking with you. Keep up the great work!
    </p>

    <div style="text-align: center;">
      <a href="https://flexiryde.com" class="cta-btn">View Your Profile →</a>
    </div>
  `;
}

// ==================== EMAIL #7: DRIVER APPLICATION SUBMITTED ====================

function buildDriverSubmittedEmail(partnerName, driverName) {
    return `
    <h2 class="greeting">Driver Application Received ✉️</h2>
    <p class="subtitle">Hi ${partnerName}, thank you for submitting a driver application${driverName ? ` for <strong>${driverName}</strong>` : ''}. Our team will review the driver's details and documents.</p>

    <div class="success-box">
      <div class="success-icon">🚗</div>
      <p class="success-title">Application Under Review</p>
      <p class="success-text">Our team has received the driver documentation</p>
    </div>

    <div class="info-card">
      <h3>⏱️ What Happens Next</h3>
      ${driverName ? `
      <div class="info-row">
        <span class="info-label">Driver Name</span>
        <span class="info-value">${driverName}</span>
      </div>
      ` : ''}
      <div class="info-row">
        <span class="info-label">Review Period</span>
        <span class="info-value">Within 48 hours</span>
      </div>
      <div class="info-row">
        <span class="info-label">Notification</span>
        <span class="info-value">Via email & in-app</span>
      </div>
      <div class="info-row">
        <span class="info-label">Current Status</span>
        <span class="info-value"><span class="status-badge badge-pending" style="font-size: 10px;">Pending Review</span></span>
      </div>
    </div>

    <p style="color: #6B7280; font-size: 13px; line-height: 1.6; margin: 20px 0;">
      Our team will verify the driver's license, identification, and other submitted documents. You'll receive an email notification once the driver has been approved and verified.
    </p>

    <div class="warning-box">
      <p>📩 <strong>You'll receive an email once the driver is approved — typically within 48 hours.</strong></p>
    </div>
  `;
}

// ==================== EMAIL #8: DRIVER APPROVED ====================

function buildDriverApprovedEmail(partnerName, driverName) {
    return `
    <h2 class="greeting">Congratulations! 🎉</h2>
    <p class="subtitle">Hi ${partnerName}, great news! The driver${driverName ? ` <strong>${driverName}</strong>` : ''} has been <strong>approved and verified</strong>.</p>

    <div class="success-box">
      <div class="success-icon">✅</div>
      <p class="success-title">Driver Verified Successfully!</p>
      <p class="success-text">${driverName || 'Your driver'} is now verified and ready to be assigned to bookings</p>
    </div>

    <div class="info-card">
      <h3>🚀 What You Can Do Now</h3>
      ${driverName ? `
      <div class="info-row">
        <span class="info-label">Driver</span>
        <span class="info-value">${driverName}</span>
      </div>
      ` : ''}
      <div class="info-row">
        <span class="info-label">Verification Status</span>
        <span class="info-value"><span class="status-badge badge-confirmed" style="font-size: 10px;">✓ Verified</span></span>
      </div>
      <div class="info-row">
        <span class="info-label">Assignment Status</span>
        <span class="info-value">Ready for bookings</span>
      </div>
    </div>

    <div class="steps-card">
      <h3>📌 Assign the Driver to a Booking</h3>
      <ol>
        <li><strong>Open FlexiRyde Partner App</strong> — Launch the app on your device</li>
        <li><strong>Go to Orders</strong> — Navigate to the Orders screen</li>
        <li><strong>Select a Confirmed Booking</strong> — Tap any confirmed booking</li>
        <li><strong>Tap "Assign Driver"</strong> — Select ${driverName || 'the driver'} from the list of verified drivers</li>
      </ol>
    </div>

    <div style="text-align: center;">
      <a href="https://flexiryde.com" class="cta-btn">Assign to Booking →</a>
    </div>
  `;
}

// ==================== EMAIL #9: WITHDRAWAL REQUESTED ====================

function buildWithdrawalRequestedEmail(partnerName, amount, requestDate, bankName, accountNumber) {
    const maskedAccount = accountNumber ? `****${accountNumber.slice(-4)}` : 'N/A';

    return `
    <h2 class="greeting">Withdrawal Request Submitted 💸</h2>
    <p class="subtitle">Hi ${partnerName}, we've received your withdrawal request. Here are the details of your payout request.</p>

    <div class="info-card">
      <h3>📋 Withdrawal Details</h3>
      <div class="info-row">
        <span class="info-label">Amount Requested</span>
        <span class="info-value" style="color: #D4AF37; font-weight: 700; font-size: 16px;">${formatAmount(amount)}</span>
      </div>
      <div class="info-row">
        <span class="info-label">Date Requested</span>
        <span class="info-value">${requestDate}</span>
      </div>
      <div class="info-row">
        <span class="info-label">Bank</span>
        <span class="info-value">${bankName || 'N/A'}</span>
      </div>
      <div class="info-row">
        <span class="info-label">Account</span>
        <span class="info-value">${maskedAccount}</span>
      </div>
      <div class="info-row">
        <span class="info-label">Status</span>
        <span class="info-value"><span class="status-badge badge-pending" style="font-size: 10px;">Processing</span></span>
      </div>
    </div>

    <div class="amount-highlight">
      <p class="amount-label">Withdrawal Amount</p>
      <p class="amount-value">${formatAmount(amount)}</p>
    </div>

    <div class="warning-box">
      <p>⏳ <strong>Your payout will be processed and sent to your bank account within 72 hours.</strong></p>
    </div>

    <p style="color: #6B7280; font-size: 13px; line-height: 1.6; margin: 20px 0;">
      You'll receive a confirmation email once the transfer has been completed. If you have any questions about your withdrawal, please don't hesitate to contact our support team.
    </p>
  `;
}

// ==================== EMAIL #10: PAYOUT COMPLETED ====================

function buildPayoutCompletedEmail(partnerName, amount, reference, bankName, accountNumber, completedDate) {
    const maskedAccount = accountNumber ? `****${accountNumber.slice(-4)}` : 'N/A';

    return `
    <h2 class="greeting">Payout Completed ✅</h2>
    <p class="subtitle">Hi ${partnerName}, your payout has been successfully processed and the funds have been transferred to your bank account.</p>

    <div class="success-box">
      <div class="success-icon">🏦</div>
      <p class="success-title">Transfer Successful!</p>
      <p class="success-text">Funds have been sent to your bank account</p>
    </div>

    <div class="info-card">
      <h3>🧾 Payout Receipt</h3>
      <div class="info-row">
        <span class="info-label">Amount Paid</span>
        <span class="info-value" style="color: #059669; font-weight: 700; font-size: 16px;">${formatAmount(amount)}</span>
      </div>
      <div class="info-row">
        <span class="info-label">Reference</span>
        <span class="info-value">${reference || 'N/A'}</span>
      </div>
      <div class="info-row">
        <span class="info-label">Bank</span>
        <span class="info-value">${bankName || 'N/A'}</span>
      </div>
      <div class="info-row">
        <span class="info-label">Account</span>
        <span class="info-value">${maskedAccount}</span>
      </div>
      <div class="info-row">
        <span class="info-label">Date Completed</span>
        <span class="info-value">${completedDate || formatDate(new Date())}</span>
      </div>
      <div class="info-row">
        <span class="info-label">Status</span>
        <span class="info-value"><span class="status-badge badge-completed" style="font-size: 10px;">✓ Completed</span></span>
      </div>
    </div>

    <div class="amount-highlight">
      <p class="amount-label">Amount Transferred</p>
      <p class="amount-value">${formatAmount(amount)}</p>
    </div>

    <p style="color: #6B7280; font-size: 13px; line-height: 1.6; margin: 20px 0;">
      Please allow up to 24 hours for the funds to reflect in your bank account depending on your bank's processing time. Keep this email as your payout receipt for your records.
    </p>
  `;
}


// ==================== FIRESTORE TRIGGER: BOOKING STATUS CHANGE ====================

exports.onPartnerBookingStatusChange = onDocumentUpdated({
    document: 'bookings/{bookingId}',
    region: 'us-central1',
    secrets: ['RESEND_API_KEY'],
    memory: '256MiB',
    cpu: 0.083,
    minInstances: 0,
}, async (event) => {
    const beforeData = event.data.before.data();
    const afterData = event.data.after.data();
    const bookingId = event.params.bookingId;

    const oldStatus = beforeData.status;
    const newStatus = afterData.status;

    // Only proceed if status actually changed
    if (oldStatus === newStatus) return null;

    const partnerId = afterData.hostId;
    if (!partnerId) {
        logger.warn(`No hostId found for booking ${bookingId}`);
        return null;
    }

    // Fetch partner data for email
    const partner = await getPartnerData(partnerId);
    if (!partner || !partner.email) {
        logger.warn(`No partner or email found for partner ${partnerId}`);
        return null;
    }

    const partnerName = getPartnerName(partner);
    const partnerEmail = partner.email;

    let subject = '';
    let bodyHtml = '';

    switch (newStatus) {
        case 'pending':
            // Only send if the booking is newly created (old status doesn't exist or is different)
            if (oldStatus) return null; // Don't send if transitioning from another status to pending
            subject = `📋 New Booking Request — #${bookingId.substring(0, 8).toUpperCase()}`;
            bodyHtml = buildNewBookingEmail(partnerName, afterData, bookingId);
            break;

        case 'confirmed':
            subject = `💰 Payment Received — Booking #${bookingId.substring(0, 8).toUpperCase()} Confirmed`;
            bodyHtml = buildPaymentReceivedEmail(partnerName, afterData, bookingId);
            break;

        case 'ongoing':
            subject = `🚗 Ride Started — Booking #${bookingId.substring(0, 8).toUpperCase()}`;
            bodyHtml = buildRideStartedEmail(partnerName, afterData, bookingId);
            break;

        case 'completed':
            subject = `✅ Ride Completed — Booking #${bookingId.substring(0, 8).toUpperCase()}`;
            bodyHtml = buildRideCompletedEmail(partnerName, afterData, bookingId);
            break;

        default:
            return null; // Don't send emails for other statuses
    }

    // Idempotency: Check if email was already sent for this status change
    const emailLogId = `${bookingId}_${newStatus}_partner`;
    const emailLogRef = db.collection('partner_email_logs').doc(emailLogId);
    const emailLog = await emailLogRef.get();
    if (emailLog.exists) {
        logger.info(`Partner email already sent for ${emailLogId}, skipping.`);
        return null;
    }

    // Send the email
    const sent = await sendPartnerEmail(partnerEmail, subject, bodyHtml);

    // Log it
    await emailLogRef.set({
        bookingId,
        partnerId,
        partnerEmail,
        status: newStatus,
        sent,
        sentAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    logger.info(`📧 Partner booking email sent: ${newStatus} → ${partnerEmail} for booking ${bookingId}`);
    return null;
});

// Also handle newly created bookings (pending status on creation)
exports.onNewPartnerBooking = onDocumentCreated({
    document: 'bookings/{bookingId}',
    region: 'us-central1',
    secrets: ['RESEND_API_KEY'],
    memory: '256MiB',
    cpu: 0.083,
    minInstances: 0,
}, async (event) => {
    const data = event.data.data();
    const bookingId = event.params.bookingId;

    if (data.status !== 'pending') return null;

    const partnerId = data.hostId;
    if (!partnerId) return null;

    const partner = await getPartnerData(partnerId);
    if (!partner || !partner.email) return null;

    const partnerName = getPartnerName(partner);

    // Idempotency check
    const emailLogId = `${bookingId}_pending_partner`;
    const emailLogRef = db.collection('partner_email_logs').doc(emailLogId);
    const emailLog = await emailLogRef.get();
    if (emailLog.exists) return null;

    const subject = `📋 New Booking Request — #${bookingId.substring(0, 8).toUpperCase()}`;
    const bodyHtml = buildNewBookingEmail(partnerName, data, bookingId);
    const sent = await sendPartnerEmail(partner.email, subject, bodyHtml);

    await emailLogRef.set({
        bookingId,
        partnerId,
        partnerEmail: partner.email,
        status: 'pending',
        sent,
        sentAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    return null;
});


// ==================== CALLABLE: VERIFICATION BADGE SUBMITTED ====================

exports.sendVerificationSubmittedEmail = onCall({
    secrets: ['RESEND_API_KEY'],
    region: 'us-central1',
    memory: '256MiB',
    cpu: 0.083,
    minInstances: 0,
}, async (request) => {
    const userId = request.auth?.uid;
    if (!userId) throw new HttpsError('unauthenticated', 'User must be authenticated');

    const partner = await getPartnerData(userId);
    if (!partner || !partner.email) {
        throw new HttpsError('not-found', 'Partner profile or email not found');
    }

    const partnerName = getPartnerName(partner);
    const subject = '📋 Verification Badge Application Received';
    const bodyHtml = buildVerificationSubmittedEmail(partnerName);

    await sendPartnerEmail(partner.email, subject, bodyHtml);

    return { success: true, message: 'Verification submitted email sent' };
});


// ==================== CALLABLE: VERIFICATION BADGE APPROVED ====================

exports.sendVerificationApprovedEmail = onCall({
    secrets: ['RESEND_API_KEY'],
    region: 'us-central1',
    memory: '256MiB',
    cpu: 0.083,
    minInstances: 0,
}, async (request) => {
    const { partnerId } = request.data;
    if (!partnerId) throw new HttpsError('invalid-argument', 'partnerId is required');

    const partner = await getPartnerData(partnerId);
    if (!partner || !partner.email) {
        throw new HttpsError('not-found', 'Partner profile or email not found');
    }

    const partnerName = getPartnerName(partner);
    const subject = '🎉 Congratulations! Your Verification Badge is Approved';
    const bodyHtml = buildVerificationApprovedEmail(partnerName);

    await sendPartnerEmail(partner.email, subject, bodyHtml);

    return { success: true, message: 'Verification approved email sent' };
});


// ==================== CALLABLE: DRIVER SUBMITTED ====================

exports.sendDriverSubmittedEmail = onCall({
    secrets: ['RESEND_API_KEY'],
    region: 'us-central1',
    memory: '256MiB',
    cpu: 0.083,
    minInstances: 0,
}, async (request) => {
    const userId = request.auth?.uid;
    if (!userId) throw new HttpsError('unauthenticated', 'User must be authenticated');

    const { driverName } = request.data || {};

    const partner = await getPartnerData(userId);
    if (!partner || !partner.email) {
        throw new HttpsError('not-found', 'Partner profile or email not found');
    }

    const partnerName = getPartnerName(partner);
    const subject = '📋 Driver Application Received';
    const bodyHtml = buildDriverSubmittedEmail(partnerName, driverName || '');

    await sendPartnerEmail(partner.email, subject, bodyHtml);

    return { success: true, message: 'Driver submitted email sent' };
});


// ==================== CALLABLE: DRIVER APPROVED ====================

exports.sendDriverApprovedEmail = onCall({
    secrets: ['RESEND_API_KEY'],
    region: 'us-central1',
    memory: '256MiB',
    cpu: 0.083,
    minInstances: 0,
}, async (request) => {
    const { partnerId, driverName } = request.data;
    if (!partnerId) throw new HttpsError('invalid-argument', 'partnerId is required');

    const partner = await getPartnerData(partnerId);
    if (!partner || !partner.email) {
        throw new HttpsError('not-found', 'Partner profile or email not found');
    }

    const partnerName = getPartnerName(partner);
    const subject = `🎉 Congratulations! Driver ${driverName || ''} is Now Verified`;
    const bodyHtml = buildDriverApprovedEmail(partnerName, driverName || '');

    await sendPartnerEmail(partner.email, subject, bodyHtml);

    return { success: true, message: 'Driver approved email sent' };
});


// ==================== CALLABLE: WITHDRAWAL REQUESTED ====================

exports.sendWithdrawalRequestedEmail = onCall({
    secrets: ['RESEND_API_KEY'],
    region: 'us-central1',
    memory: '256MiB',
    cpu: 0.083,
    minInstances: 0,
}, async (request) => {
    const userId = request.auth?.uid;
    if (!userId) throw new HttpsError('unauthenticated', 'User must be authenticated');

    const { amount, bankName, accountNumber } = request.data;
    if (!amount) throw new HttpsError('invalid-argument', 'amount is required');

    const partner = await getPartnerData(userId);
    if (!partner || !partner.email) {
        throw new HttpsError('not-found', 'Partner profile or email not found');
    }

    const partnerName = getPartnerName(partner);
    const requestDate = new Date().toLocaleDateString('en-US', {
        weekday: 'short',
        year: 'numeric',
        month: 'short',
        day: 'numeric',
        hour: '2-digit',
        minute: '2-digit',
    });

    const subject = `💸 Withdrawal Request — ${formatAmount(amount)}`;
    const bodyHtml = buildWithdrawalRequestedEmail(partnerName, amount, requestDate, bankName || '', accountNumber || '');

    await sendPartnerEmail(partner.email, subject, bodyHtml);

    return { success: true, message: 'Withdrawal request email sent' };
});


// ==================== CALLABLE: PAYOUT COMPLETED ====================

exports.sendPayoutCompletedEmail = onCall({
    secrets: ['RESEND_API_KEY'],
    region: 'us-central1',
    memory: '256MiB',
    cpu: 0.083,
    minInstances: 0,
}, async (request) => {
    const { partnerId, amount, reference, bankName, accountNumber } = request.data;
    if (!partnerId || !amount) throw new HttpsError('invalid-argument', 'partnerId and amount are required');

    const partner = await getPartnerData(partnerId);
    if (!partner || !partner.email) {
        throw new HttpsError('not-found', 'Partner profile or email not found');
    }

    const partnerName = getPartnerName(partner);
    const completedDate = new Date().toLocaleDateString('en-US', {
        weekday: 'short',
        year: 'numeric',
        month: 'short',
        day: 'numeric',
        hour: '2-digit',
        minute: '2-digit',
    });

    const subject = `✅ Payout Completed — ${formatAmount(amount)} Paid to Your Bank`;
    const bodyHtml = buildPayoutCompletedEmail(partnerName, amount, reference || '', bankName || '', accountNumber || '', completedDate);

    await sendPartnerEmail(partner.email, subject, bodyHtml);

    return { success: true, message: 'Payout completed email sent' };
});

// Helper for direct server-to-server calls
exports.sendPayoutCompletedEmailHelper = async (partnerId, amount, reference, bankName, accountNumber) => {
    if (!partnerId || !amount) return;

    const partner = await getPartnerData(partnerId);
    if (!partner || !partner.email) return;

    const partnerName = getPartnerName(partner);
    const completedDate = new Date().toLocaleDateString('en-US', {
        weekday: 'short',
        year: 'numeric',
        month: 'short',
        day: 'numeric',
        hour: '2-digit',
        minute: '2-digit',
    });

    const subject = `✅ Payout Completed — ${formatAmount(amount)} Paid to Your Bank`;
    const bodyHtml = buildPayoutCompletedEmail(partnerName, amount, reference || '', bankName || '', accountNumber || '', completedDate);

    await sendPartnerEmail(partner.email, subject, bodyHtml);
};
