import 'package:app/doctor_appointments_screen.dart';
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
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not launch video call.')));
    }
  }

  Future<void> _showPrescriptionDialog() async {
    String? selectedPatientId;
    String? selectedPatientName;
    String medication = '';
    bool useInterval = false;
    int intervalHours = 6;
    int intervalTimes = 1;
    List<Map<String, dynamic>> timesAndDosages = [];
    String intervalDosage = '';
    DateTime? dailyEndDate;

    // Fetch patients from appointments
    final appointments =
        await FirebaseFirestore.instance
            .collection('appointments')
            .where(
              'doctorId',
              isEqualTo: FirebaseAuth.instance.currentUser?.uid,
            )
            .get();
    if (!mounted) return;
    final patients = <String, String>{};
    for (var doc in appointments.docs) {
      final data = doc.data();
      patients[data['patientId']] = data['patientName'] ?? 'Unknown';
    }
    if (patients.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('No patients found.')));
      return;
    }

    await showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            return AlertDialog(
              title: const Text('Set Prescription'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      decoration: const InputDecoration(labelText: 'Patient'),
                      items: patients.entries.map((entry) {
                        return DropdownMenuItem<String>(
                          value: entry.key,
                          child: Text(entry.value),
                        );
                      }).toList(),
                      onChanged: (val) {
                        setState(() {
                          selectedPatientId = val;
                          selectedPatientName = patients[val!] ?? 'Unknown';
                        });
                      },
                    ),
                    TextField(
                      decoration: const InputDecoration(
                        labelText: 'Medication',
                      ),
                      onChanged: (val) => medication = val,
                    ),
                    SwitchListTile(
                      title: const Text('Use interval (e.g., every 6 hours)'),
                      value: useInterval,
                      onChanged: (val) {
                        setState(() => useInterval = val);
                      },
                    ),
                    if (useInterval) ...[
                      TextField(
                        decoration: const InputDecoration(
                          labelText: 'Interval (hours)',
                        ),
                        keyboardType: TextInputType.number,
                        onChanged: (val) {
                          intervalHours = int.tryParse(val) ?? 6;
                        },
                      ),
                      TextField(
                        decoration: const InputDecoration(
                          labelText: 'Number of times',
                        ),
                        keyboardType: TextInputType.number,
                        onChanged: (val) {
                          intervalTimes = int.tryParse(val) ?? 1;
                        },
                      ),
                      TextField(
                        decoration: const InputDecoration(
                          labelText: 'Dosage per interval',
                        ),
                        onChanged: (val) => intervalDosage = val,
                      ),
                    ] else ...[
                      Column(
                        children: [
                          ElevatedButton(
                            child: const Text('Add Time & Dosage'),
                            onPressed: () async {
                              // Add a time and dosage entry
                              TimeOfDay? pickedTime = await showTimePicker(
                                context: ctx,
                                initialTime: TimeOfDay.now(),
                              );
                              if (pickedTime != null) {
                                TextEditingController dosageController = TextEditingController();
                                await showDialog(
                                  context: ctx,
                                  builder: (dosageCtx) {
                                    return AlertDialog(
                                      title: const Text('Enter Dosage'),
                                      content: TextField(
                                        controller: dosageController,
                                        decoration: const InputDecoration(
                                          labelText: 'Dosage',
                                        ),
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.of(dosageCtx).pop(),
                                          child: const Text('Cancel'),
                                        ),
                                        ElevatedButton(
                                          onPressed: () {
                                            if (dosageController.text.trim().isNotEmpty) {
                                              setState(() {
                                                timesAndDosages.add({
                                                  'time': pickedTime,
                                                  'dosage': dosageController.text.trim(),
                                                });
                                              });
                                              Navigator.of(dosageCtx).pop();
                                            }
                                          },
                                          child: const Text('Add'),
                                        ),
                                      ],
                                    );
                                  },
                                );
                              }
                            },
                          ),
                          ...timesAndDosages.map((td) {
                            final t = td['time'] as TimeOfDay;
                            return ListTile(
                              title: Text('Time: ${t.format(ctx)}, Dosage: ${td['dosage']}'),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () {
                                  setState(() {
                                    timesAndDosages.remove(td);
                                  });
                                },
                              ),
                            );
                          }).toList(),
                          ListTile(
                            title: const Text('Select End Date'),
                            subtitle: Text(dailyEndDate == null
                                ? 'No date selected'
                                : '${dailyEndDate!.toLocal()}'.split(' ')[0]),
                            trailing: const Icon(Icons.calendar_today),
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: ctx,
                                initialDate: DateTime.now().add(const Duration(days: 1)),
                                firstDate: DateTime.now(),
                                lastDate: DateTime.now().add(const Duration(days: 365)),
                              );
                              if (picked != null) {
                                setState(() {
                                  dailyEndDate = picked;
                                });
                              }
                            },
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (selectedPatientId == null ||
                        medication.isEmpty ||
                        (useInterval
                            ? intervalDosage.isEmpty || intervalTimes < 1
                            : timesAndDosages.isEmpty || dailyEndDate == null)) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Please fill all fields.'),
                        ),
                      );
                      return;
                    }
                    Map<String, dynamic> prescriptionData = {
                      'doctorId': FirebaseAuth.instance.currentUser?.uid,
                      'doctorName': fullName ?? 'Doctor',
                      'patientId': selectedPatientId,
                      'patientName': selectedPatientName,
                      'medication': medication,
                      'createdAt': Timestamp.now(),
                    };
                    if (useInterval) {
                      prescriptionData['intervalHours'] = intervalHours;
                      prescriptionData['intervalDosage'] = intervalDosage;
                      prescriptionData['intervalTimes'] = intervalTimes;
                      final now = DateTime.now();
                      final endDate = now.add(Duration(hours: intervalHours * intervalTimes));
                      prescriptionData['endDate'] = Timestamp.fromDate(endDate);
                    } else {
                      prescriptionData['timesAndDosages'] =
                          timesAndDosages.map((td) {
                            final t = td['time'] as TimeOfDay;
                            return {
                              'hour': t.hour,
                              'minute': t.minute,
                              'dosage': td['dosage'],
                            };
                          }).toList();
                      prescriptionData['endDate'] = Timestamp.fromDate(dailyEndDate!);
                    }
                    await FirebaseFirestore.instance
                        .collection('prescriptions')
                        .add(prescriptionData);
                    if (!mounted) return;
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Prescription set!')),
                    );
                  },
                  child: const Text('Set'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _logout(BuildContext context) async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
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
      if (!mounted) return;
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
                      iconColor ?? (isProfile ? Colors.white : Colors.blue.shade700),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: textColor ?? (isProfile ? Colors.white : Colors.black87),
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
                decoration: const BoxDecoration(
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
              title: 'TeleHealth',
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
              icon: Icons.home_filled,
              title: 'In-Person Appointments',
              backgroundColor: Colors.white,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const DoctorAppointmentsScreen(),
                  ),
                );
              },
              iconColor: Colors.blue.shade700,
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
            _buildDashboardCard(
              icon: Icons.medication,
              title: 'Set Prescription',
              backgroundColor: Colors.white,
              onTap: _showPrescriptionDialog,
              iconColor: Colors.green,
              textColor: Colors.black87,
            ),
          ],
        ),
      ),
    );
  }
}