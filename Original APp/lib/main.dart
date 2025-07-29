import 'package:app/my_appointment_screen_p.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'splash_screen.dart';
import 'onboarding_screen.dart';
import 'login_screen.dart';
import 'signup_screen.dart';
import 'patient_dashboard_screen.dart';
import 'doctor_dashboard_screen.dart';
import 'profile_screen.dart';
import 'book_appointment_screen.dart';
// import 'chat_with_doctor_screen.dart';
// import 'chat_with_patient_screen.dart';
import 'doctor_appointments_screen.dart';
import 'noti_service.dart';

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  // Handle background message here
  debugPrint('Handling a background message: ${message.messageId}');
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  // Initialize local notifications
  await NotiService().init();

  // Request notification permission for Android 13+ and iOS
  await FirebaseMessaging.instance.requestPermission();

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // Listen for foreground messages
  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    final notification = message.notification;
    final data = message.data;
    // Show notification for received messages in foreground
    NotiService().showNotification(
      title: notification?.title ?? data['senderName'] ?? 'New Message',
      body: notification?.body ?? data['text'] ?? '',
      payload:
          data['chatType'] == 'doctor'
              ? 'doctor:${data['doctorId']}:${data['doctorName']}'
              : 'patient:${data['patientId']}:${data['doctorId']}',
    );
  });

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: NotiService.navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'Medical App',
      theme: ThemeData(
        brightness: Brightness.light,
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: const Color(0xFFF5F9FF),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF4e8ef7),
          foregroundColor: Colors.white,
        ),
        cardTheme: CardTheme(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: const Color(0xFF181A20),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF22242A),
          foregroundColor: Colors.white,
        ),
        cardTheme: CardTheme(
          color: const Color(0xFF23262F),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        snackBarTheme: const SnackBarThemeData(
          backgroundColor: Colors.black87,
          contentTextStyle: TextStyle(color: Colors.white),
        ),
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: Color(0xFF23262F),
          border: OutlineInputBorder(),
        ),
      ),
      themeMode: ThemeMode.system, // Uses system setting (light/dark)
      home: const AuthGate(),
      routes: {
        '/onboarding': (_) => const OnboardingScreen(),
        '/login': (_) => const LoginScreen(),
        '/signup': (_) => const SignupScreen(),
        '/patient_dashboard': (_) => const PatientDashboardScreen(),
        '/doctor_dashboard': (_) => const DoctorDashboardScreen(),
        '/profile': (_) => const ProfileScreen(),
        '/book_appointment': (_) => const BookAppointmentScreen(),
        '/my_appointments': (_) => const MyAppointmentsScreen(),
        // '/chat_with_doctor':
        //   (context) => ChatWithDoctorScreen(
        //     doctorId: actualDoctorId, // <-- Pass the real doctorId here
        //     doctorName: actualDoctorName, // <-- Pass the real doctorName here
        //     patientId: actualPatientId, // <-- Optionally pass patientId if needed
        //   ),
        '/doctor_appointments': (_) => const DoctorAppointmentsScreen(),
      },
    );
  }
}

/// Decides which screen to show based on authentication & user role
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (ctx, authSnap) {
        // Still initializing
        if (authSnap.connectionState == ConnectionState.waiting) {
          return const SplashScreen();
        }

        final user = authSnap.data;
        if (user == null) {
          // Not signed in → start splash→onboarding→login flow
          return const SplashScreen();
        }

        // Signed in → fetch role from Firestore
        return FutureBuilder<DocumentSnapshot>(
          future:
              FirebaseFirestore.instance
                  .collection('users')
                  .doc(user.uid)
                  .get(),
          builder: (ctx, roleSnap) {
            if (roleSnap.connectionState == ConnectionState.waiting) {
              return const SplashScreen();
            }
            if (!roleSnap.hasData || !roleSnap.data!.exists) {
              // No user doc → fall back to login (or signup)
              return const LoginScreen();
            }

            final data = roleSnap.data!.data() as Map<String, dynamic>;
            final role = data['role'] as String? ?? 'Patient';

            // Route
            if (role == 'Doctor') {
              return const DoctorDashboardScreen();
            } else {
              return const PatientDashboardScreen();
            }
          },
        );
      },
    );
  }
}

// class ChatScreenNavigator {
//   static void navigateToChatScreen(
//     BuildContext context,
//     String actualDoctorId,
//     String actualDoctorName,
//     // String actualPatientId,
//   ) {
//     Navigator.push(
//       context,
//       MaterialPageRoute(
//         builder:
//             (_) => ChatWithDoctorScreen(
//               doctorId: actualDoctorId,
//               doctorName: actualDoctorName,
//               // patientId: actualPatientId,
//             ),
//       ),
//     );
//   }
// }
