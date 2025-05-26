import 'package:app/doctor_selection_screen.dart';
import 'package:app/my_appointment_screen_p.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';

import 'profile_screen.dart';
import 'book_appointment_screen.dart';

class PatientDashboardScreen extends StatefulWidget {
  const PatientDashboardScreen({super.key});

  @override
  State<PatientDashboardScreen> createState() => _PatientDashboardScreenState();
}

class _PatientDashboardScreenState extends State<PatientDashboardScreen> {
  String _patientName = '';
  final User? _currentUser = FirebaseAuth.instance.currentUser;

  bool _emergencySent = false;
  DateTime? _lastEmergencyTime;

  @override
  void initState() {
    super.initState();
    _fetchPatientName();
  }

  Future<void> _fetchPatientName() async {
    if (_currentUser == null) return;

    final doc =
        await FirebaseFirestore.instance
            .collection('users')
            .doc(_currentUser.uid)
            .get();

    if (doc.exists) {
      setState(() {
        _patientName = doc['fullName'] ?? '';
      });
    }
  }

  Future<void> _sendEmergencyAlert() async {
    if (_emergencySent && _lastEmergencyTime != null) {
      final difference = DateTime.now().difference(_lastEmergencyTime!);
      if (difference.inMinutes < 5) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Emergency alert already sent. Please wait before sending again.',
            ),
          ),
        );
        return;
      }
    }

    String emergencyType = '';
    await showDialog(
      context: context,
      builder: (context) {
        String tempType = '';
        return AlertDialog(
          title: const Text('Type of Emergency'),
          content: TextField(
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'Describe the emergency',
            ),
            onChanged: (value) => tempType = value,
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                emergencyType = tempType;
                Navigator.of(context).pop();
              },
              child: const Text('Send'),
            ),
          ],
        );
      },
    );

    if (emergencyType.isEmpty) return;

    // Get location if possible
    String location = 'Unknown';
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      LocationPermission permission = await Geolocator.checkPermission();
      if (!serviceEnabled) {
        await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        Position pos = await Geolocator.getCurrentPosition();
        location = 'Lat: ${pos.latitude}, Long: ${pos.longitude}';
      }
    } catch (_) {}

    // Send alert to Firestore
    await FirebaseFirestore.instance.collection('emergencies').add({
      'patientId': _currentUser?.uid,
      'patientName': _patientName,
      'emergencyType': emergencyType,
      'location': location,
      'timestamp': FieldValue.serverTimestamp(),
    });

    setState(() {
      _emergencySent = true;
      _lastEmergencyTime = DateTime.now();
    });

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Emergency alert sent to doctors!')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: const Color(0xFF4e8ef7),
        title: Text(
          _patientName.isNotEmpty
              ? 'Welcome, $_patientName'
              : 'Welcome, Patient',
          style: const TextStyle(color: Colors.white),
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: ElevatedButton.icon(
              onPressed: _emergencySent ? null : _sendEmergencyAlert,
              icon: const Icon(Icons.warning, color: Colors.white),
              label: const Text(
                'Emergency',
                style: TextStyle(color: Colors.white),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          children: [
            _buildDashboardCard(
              icon: Icons.calendar_today,
              title: 'Book Appointment',
              color: const Color(0xFF4e8ef7),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const BookAppointmentScreen(),
                  ),
                );
              },
            ),
            _buildDashboardCard(
              icon: Icons.event_note,
              title: 'My Appointments',
              color: const Color(0xFF4e8ef7),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const MyAppointmentsScreen(),
                  ),
                );
              },
            ),
            _buildDashboardCard(
              icon: Icons.chat,
              title: 'Chat with Doctor',
              color: const Color(0xFF4e8ef7),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SelectDoctorScreen()),
                );
              },
            ),
            _buildDashboardCard(
              icon: Icons.video_call,
              title: 'Video Call',
              color: const Color(0xFF4e8ef7),
              onTap: () {
                // Remove or comment out the navigation to VideoCallScreen
              },
            ),
            _buildDashboardCard(
              icon: Icons.person,
              title: 'Profile',
              color: const Color(0xFF4e8ef7),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProfileScreen()),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardCard({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              // ignore: deprecated_member_use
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
            Icon(icon, size: 50, color: color),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
