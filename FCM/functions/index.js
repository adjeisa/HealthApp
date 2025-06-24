/**
 * Import function triggers from their respective submodules:
 *
 * const {onCall} = require("firebase-functions/v2/https");
 * const {onDocumentWritten} = require("firebase-functions/v2/firestore");
 *
 * See a full list of supported triggers at https://firebase.google.com/docs/functions
 */

const {setGlobalOptions} = require("firebase-functions");
const {onRequest} = require("firebase-functions/https");
const logger = require("firebase-functions/logger");

// For cost control, you can set the maximum number of containers that can be
// running at the same time. This helps mitigate the impact of unexpected
// traffic spikes by instead downgrading performance. This limit is a
// per-function limit. You can override the limit for each function using the
// `maxInstances` option in the function's options, e.g.
// `onRequest({ maxInstances: 5 }, (req, res) => { ... })`.
// NOTE: setGlobalOptions does not apply to functions using the v1 API. V1
// functions should each use functions.runWith({ maxInstances: 10 }) instead.
// In the v1 API, each function can only serve one request per container, so
// this will be the maximum concurrent request count.
setGlobalOptions({ maxInstances: 10 });

// Create and deploy your first functions
// https://firebase.google.com/docs/functions/get-started

// exports.helloWorld = onRequest((request, response) => {
//   logger.info("Hello logs!", {structuredData: true});
//   response.send("Hello from Firebase!");
// });

const functions = require('firebase-functions');
const admin = require('firebase-admin');
admin.initializeApp();

exports.sendChatNotification = functions.firestore
  .document('messages/{messageId}')
  .onCreate(async (snap, context) => {
    try {
      const message = snap.data();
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