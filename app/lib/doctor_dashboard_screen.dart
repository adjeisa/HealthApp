import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:url_launcher/url_launcher.dart';
import 'emergency_alerts_screen.dart';
import 'patient_records_screen.dart';
import 'profile_screen.dart';
import 'patient_selection_screen.dart';
import 'doctor_video_calls_screen.dart';

class DoctorDashboardScreen extends StatefulWidget {
  const DoctorDashboardScreen({super.key});

  @override
  State<DoctorDashboardScreen> createState() => _DoctorDashboardScreenState();
}

class _DoctorDashboardScreenState extends State<DoctorDashboardScreen> {
  String? fullName;
  int _unreadMessages = 0;

  @override
  void initState() {
    super.initState();
    _loadDoctorName();
    _initFCM();
    _listenForUnreadMessages();
  }

  Future<void> _loadDoctorName() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      final doc =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      setState(() {
        fullName = doc.data()?['fullName'] ?? 'Doctor';
      });
    }
  }

  Future<void> _initFCM() async {
    FirebaseMessaging messaging = FirebaseMessaging.instance;
    await messaging.requestPermission();
    // Optionally: Save the FCM token to Firestore for this doctor
    String? token = await messaging.getToken();
    if (token != null) {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        await FirebaseFirestore.instance.collection('users').doc(uid).update({
          'fcmToken': token,
        });
      }
    }
  }

  void _listenForUnreadMessages() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    FirebaseFirestore.instance
        .collection('messages')
        .where('doctorId', isEqualTo: user.uid)
        .where('read', isEqualTo: false)
        .snapshots()
        .listen((snapshot) {
          setState(() {
            _unreadMessages = snapshot.docs.length;
          });
        });
  }

  Future<void> launchVideoCall(String url) async {
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication).catchError((
      error,
    ) {
      if (!mounted) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not launch video call: $error')),
      );
      return false;
    });
  }

  Future<void> _logout(BuildContext context) async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Confirm Logout'),
            content: const Text('Are you sure you want to logout?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Logout'),
              ),
            ],
          ),
    );

    if (shouldLogout == true) {
      await FirebaseAuth.instance.signOut();
      if (!context.mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
    }
  }

  Widget _buildDashboardCard({
    required IconData icon,
    required String title,
    required Color backgroundColor,
    required VoidCallback onTap,
    int badgeCount = 0,
    Color? iconColor,
    Color? textColor,
  }) {
    final isProfile = title == 'Edit Profile';
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        children: [
          Container(
            height: 140,
            width: double.infinity,
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.2),
                  spreadRadius: 3,
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 48,
                  color:
                      iconColor ??
                      (isProfile ? Colors.white : Colors.blue.shade700),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color:
                        textColor ??
                        (isProfile ? Colors.white : Colors.black87),
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          if (badgeCount > 0)
            Positioned(
              right: 18,
              top: 18,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  badgeCount.toString(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9FF),
      appBar: AppBar(
        backgroundColor: Colors.blue.shade800,
        elevation: 0,
        title: Text(
          'Welcome, ${fullName ?? ''}',
          style: const TextStyle(color: Colors.white),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _logout(context),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 1,
          children: [
            _buildDashboardCard(
              icon: Icons.person,
              title: 'Edit Profile',
              backgroundColor: Colors.blue.shade700,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProfileScreen()),
                );
              },
              iconColor: Colors.white,
              textColor: Colors.white,
            ),
            _buildDashboardCard(
              icon: Icons.folder_shared,
              title: 'Patient Records',
              backgroundColor: Colors.white,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PatientRecordsScreen(),
                  ),
                );
              },
              iconColor: Colors.blue.shade700,
              textColor: Colors.black87,
            ),
            _buildDashboardCard(
              icon: Icons.video_call,
              title: 'Video Calls',
              backgroundColor: Colors.white,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const DoctorVideoCallsScreen(),
                  ),
                );
              },
              iconColor: Colors.blue.shade700,
              textColor: Colors.black87,
            ),
            _buildDashboardCard(
              icon: Icons.warning_amber_rounded,
              title: 'Emergency Alerts',
              backgroundColor: Colors.white,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const EmergencyAlertsScreen(),
                  ),
                );
              },
              iconColor: Colors.redAccent,
              textColor: Colors.black87,
            ),
            _buildDashboardCard(
              icon: Icons.chat,
              title: 'Chat with Patients',
              backgroundColor: Colors.white,
              badgeCount: _unreadMessages,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PatientSelectionScreen(),
                  ),
                );
              },
              iconColor: Colors.blue.shade700,
              textColor: Colors.black87,
            ),
          ],
        ),
      ),
    );
  }
}
