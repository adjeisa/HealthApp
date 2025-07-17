/**
 * Import function triggers from their respective submodules:
 *
 * const {onCall} = require("firebase-functions/v2/https");
 * const {onDocumentWritten} = require("firebase-functions/v2/firestore");
 *
 * See a full list of supported triggers at https://firebase.google.com/docs/functions
 */


const { setGlobalOptions } = require("firebase-functions/v2/options");
const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const logger = require("firebase-functions/logger");
const admin = require("firebase-admin");
admin.initializeApp();

setGlobalOptions({ maxInstances: 10 });

exports.sendChatNotification = onDocumentCreated("messages/{messageId}", async (event) => {
  try {
    const message = event.data.data();
    const senderRole = message.role; // 'doctor' or 'patient'
    const text = message.text || '';
    let recipientId, chatType, senderName, doctorId, doctorName, patientId;

    if (senderRole === 'doctor') {
      // Doctor sent the message, notify patient
      recipientId = message.patientId;
      chatType = 'doctor';
      doctorId = message.doctorId;
      doctorName = message.doctorName || 'Doctor';
      senderName = doctorName;
      patientId = message.patientId;
    } else {
      // Patient sent the message, notify doctor
      recipientId = message.doctorId;
      chatType = 'patient';
      doctorId = message.doctorId;
      doctorName = message.doctorName || 'Doctor';
      senderName = message.patientName || 'Patient';
      patientId = message.patientId;
    }

    // Get recipient's FCM token from Firestore
    const userDoc = await admin.firestore().collection('users').doc(recipientId).get();
    const userData = userDoc.data();
    const fcmToken = userData && userData.fcmToken;
    if (!fcmToken) return null;

    // Send notification
    await admin.messaging().send({
      token: fcmToken,
      notification: {
        title: senderName,
        body: text,
      },
      data: {
        senderName,
        text,
        doctorId: doctorId || '',
        doctorName: doctorName || '',
        patientId: patientId || '',
        chatType, // 'doctor' or 'patient'
      },
    });
    return null;
  } catch (error) {
    logger.error('Error sending chat notification:', error);
    return null;
  }
});