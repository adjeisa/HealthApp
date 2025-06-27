// import 'package:flutter/material.dart';
// import 'package:flutter_local_notifications/flutter_local_notifications.dart';
// import 'chat_with_doctor_screen.dart';
// import 'chat_with_patient_screen.dart';

// class NotiService {
//   // Singleton pattern (optional, but recommended)
//   static final NotiService _instance = NotiService._internal();
//   factory NotiService() => _instance;
//   NotiService._internal();

//   final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
//       FlutterLocalNotificationsPlugin();

//   // Add a navigator key to use for navigation
//   static final GlobalKey<NavigatorState> navigatorKey =
//       GlobalKey<NavigatorState>();

//   // Initialization function
//   Future<void> init() async {
//     const AndroidInitializationSettings androidInitSettings =
//         AndroidInitializationSettings('@mipmap/ic_launcher');

//     const InitializationSettings initSettings = InitializationSettings(
//       android: androidInitSettings,
//     );

//     await flutterLocalNotificationsPlugin.initialize(
//       initSettings,
//       onDidReceiveNotificationResponse: (NotificationResponse response) {
//         final payload = response.payload;
//         if (payload != null) {
//           // Example payload: "doctor:doctorId:doctorName" or "patient:patientId:doctorId"
//           final parts = payload.split(':');
//           if (parts[0] == 'doctor') {
//             final doctorId = parts[1];
//             final doctorName = parts[2];
//             navigatorKey.currentState?.push(
//               MaterialPageRoute(
//                 builder:
//                     (_) => ChatWithDoctorScreen(
//                       doctorId: doctorId,
//                       doctorName: doctorName,
//                     ),
//               ),
//             );
//           } else if (parts[0] == 'patient') {
//             final patientId = parts[1];
//             final doctorId = parts[2];
//             navigatorKey.currentState?.push(
//               MaterialPageRoute(
//                 builder:
//                     (_) => ChatWithPatientScreen(
//                       patientId: patientId,
//                       doctorId: doctorId,
//                     ),
//               ),
//             );
//           }
//         }
//       },
//     );
//   }

//   // Notification details for Android
//   NotificationDetails _notificationDetails() {
//     const AndroidNotificationDetails androidDetails =
//         AndroidNotificationDetails(
//           'default_channel_id', // channel id
//           'General Notifications', // channel name
//           channelDescription:
//               'This channel is used for important notifications.',
//           importance: Importance.max,
//           priority: Priority.high,
//           playSound: true,
//         );
//     return const NotificationDetails(android: androidDetails);
//   }

//   Future<void> showNotification({
//     required String title,
//     required String body,
//     String? payload, // Optional: for passing data when tapped
//   }) async {
//     await flutterLocalNotificationsPlugin.show(
//       0, // Notification ID (can be any int, use 0 for simple cases)
//       title,
//       body,
//       _notificationDetails(),
//       payload: payload,
//     );
//   }
// }
