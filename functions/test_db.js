const admin = require("firebase-admin");
try { admin.initializeApp(); } catch(e) {}
async function check() {
  const db = admin.firestore();
  const snapshot = await db.collection('bookings').orderBy('createdAt', 'desc').limit(5).get();
  snapshot.forEach(doc => {
    console.log(doc.id, 'status:', doc.data().status, 'pinCode:', doc.data().pinCode, 'tripPin:', doc.data().tripPin);
  });
}
check();
