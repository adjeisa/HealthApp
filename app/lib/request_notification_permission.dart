import 'package:firebase_messaging/firebase_messaging.dart';

Future<void> requestNotificationPermission() async {
  // For Android 13+ and iOS, use FirebaseMessaging to request permission
  await FirebaseMessaging.instance.requestPermission();
}
