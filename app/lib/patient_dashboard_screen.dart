import 'package:app/PatientBookAppointmentScreen.dart';
import 'package:app/doctor_inpersonappoinment.dart';
import 'package:app/doctor_selection_screen.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'patient_profile_screen.dart';
import 'my_video_calls_screen.dart';
import 'noti_service.dart';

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
  int _unreadMessages = 0;
  List<Map<String, dynamic>> _prescriptions = [];

  @override
  void initState() {
    super.initState();
    _fetchPatientName();
    _listenForUnreadMessages();
    _fetchPrescriptionsAndScheduleNotifications();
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

  Future<void> _fetchPrescriptionsAndScheduleNotifications() async {
    if (_currentUser == null) return;
    final snap =
        await FirebaseFirestore.instance
            .collection('prescriptions')
            .where('patientId', isEqualTo: _currentUser.uid)
            .get();
    final List<Map<String, dynamic>> prescriptions = [];
    for (var doc in snap.docs) {
      final data = doc.data();
      prescriptions.add(data);
      // Schedule notification for prescription time
      if (data['time'] != null) {
        DateTime? time;
        if (data['time'] is Timestamp) {
          time = (data['time'] as Timestamp).toDate();
        } else if (data['time'] is DateTime) {
          time = data['time'];
        }
        if (time != null && time.isAfter(DateTime.now())) {
          await NotiService().scheduleNotification(
            id: time.millisecondsSinceEpoch % 100000,
            title: 'Prescription Reminder',
            body: 'Take ${data['medication']} (${data['dosage']})',
            scheduledTime: time,
          );
        }
      }
    }
    setState(() {
      _prescriptions = prescriptions;
    });
  }

  void _listenForUnreadMessages() {
    if (_currentUser == null) return;
    FirebaseFirestore.instance
        .collection('messages')
        .where('patientId', isEqualTo: _currentUser.uid)
        .where('read', isEqualTo: false)
        .snapshots()
        .listen((snapshot) {
          setState(() {
            _unreadMessages = snapshot.docs.length;
          });
        });
  }

  Future<void> _sendEmergencyAlert() async {
    if (_emergencySent && _lastEmergencyTime != null) {
      final difference = DateTime.now().difference(_lastEmergencyTime!);
      if (difference.inMinutes < 5) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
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
              onPressed: () => Navigator.of(context).pop(),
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

    if (!mounted) return;
    if (emergencyType.isEmpty) return;

    await FirebaseFirestore.instance.collection('emergencies').add({
      'patientId': _currentUser?.uid,
      'patientName': _patientName,
      'emergencyType': emergencyType,
      'timestamp': FieldValue.serverTimestamp(),
    });

    if (!mounted) return;
    setState(() {
      _emergencySent = true;
      _lastEmergencyTime = DateTime.now();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Emergency alert sent to doctors!')),
    );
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
                      iconColor ??
                      (isProfile ? Colors.white : const Color(0xFF4e8ef7)),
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
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _logout(context),
          ),/*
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
       */ ],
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
              icon: Icons.chat,
              title: 'Chat with Doctor',
              backgroundColor: Colors.white,
              badgeCount: _unreadMessages,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SelectDoctorScreen()),
                );
              },
              iconColor: const Color(0xFF4e8ef7),
              textColor: Colors.black87,
            ),
            _buildDashboardCard(
              icon: Icons.event_available,
              title: 'In-Person Appointments',
              backgroundColor: Colors.white,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PatientBookAppointmentScreen(),
                  ),
                );
              },
              iconColor: Colors.deepPurple,
              textColor: Colors.black87,
            ),
            _buildDashboardCard(
              icon: Icons.medication,
              title: 'My Prescriptions',
              backgroundColor: Colors.white,
              onTap: () {
                showModalBottomSheet(
                  context: context,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                  ),
                  builder: (ctx) {
                    return Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Prescriptions',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (_prescriptions.isEmpty)
                            const Text('No prescriptions found.'),
                          ..._prescriptions.map((p) {
                            return Card(
                              margin: const EdgeInsets.symmetric(vertical: 6),
                              child: Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.medication,
                                          color: Colors.blue,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            p['medication'] ?? '',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Prescribed by: ${p['doctorName'] ?? ''}',
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                    if (p['timesAndDosages'] != null &&
                                        p['timesAndDosages'] is List) ...[
                                      const SizedBox(height: 8),
                                      const Text(
                                        'Dosage Schedule:',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      ...List<Widget>.from(
                                        (p['timesAndDosages'] as List).map((
                                          td,
                                        ) {
                                          final hour = td['hour'] ?? 0;
                                          final minute = td['minute'] ?? 0;
                                          final dosage = td['dosage'] ?? '';
                                          final timeStr = TimeOfDay(
                                            hour: hour,
                                            minute: minute,
                                          ).format(context);
                                          return Padding(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 2.0,
                                            ),
                                            child: Text(
                                              'Time: $timeStr, Dosage: $dosage',
                                            ),
                                          );
                                        }),
                                      ),
                                    ] else if (p['intervalHours'] != null &&
                                        p['intervalDosage'] != null) ...[
                                      const SizedBox(height: 8),
                                      Text(
                                        'Take ${p['intervalDosage']} every ${p['intervalHours']} hours',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ],
                      ),
                    );
                  },
                );
              },
              iconColor: Colors.blue.shade700,
              textColor: Colors.black87,
            ),
            _buildDashboardCard(
              icon: Icons.video_call,
              title: 'Video Call',
              backgroundColor: Colors.white,
              onTap: () async {
                showModalBottomSheet(
                  context: context,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                  ),
                  builder: (context) {
                    DateTime? scheduledDate;
                    TimeOfDay? scheduledTime;
                    String? selectedDoctorId;
                    String? selectedDoctorName;
                    bool isSubmitting = false;
                    return StatefulBuilder(
                      builder: (context, setModalState) {
                        return Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'Video Call Options',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton.icon(
                                icon: const Icon(Icons.flash_on),
                                label: const Text('Request Immediate Call'),
                                onPressed:
                                    isSubmitting
                                        ? null
                                        : () async {
                                          setModalState(
                                            () => isSubmitting = true,
                                          );
                                          final doctors =
                                              await FirebaseFirestore.instance
                                                  .collection('users')
                                                  .where(
                                                    'userType',
                                                    isEqualTo: 'Doctor',
                                                  )
                                                  .get();
                                          if (doctors.docs.isEmpty) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                  'No doctors available.',
                                                ),
                                              ),
                                            );
                                            setModalState(
                                              () => isSubmitting = false,
                                            );
                                            return;
                                          }
                                          String? tempDoctorId;
                                          await showDialog(
                                            context: context,
                                            builder: (ctx) {
                                              return AlertDialog(
                                                title: const Text(
                                                  'Select Doctor',
                                                ),
                                                content: DropdownButtonFormField<
                                                  String
                                                >(
                                                  items:
                                                      doctors.docs.map((doc) {
                                                        final data = doc.data();
                                                        return DropdownMenuItem<
                                                          String
                                                        >(
                                                          value: doc.id,
                                                          child: Text(
                                                            data['fullName'] ??
                                                                '',
                                                          ),
                                                        );
                                                      }).toList(),
                                                  onChanged:
                                                      (val) =>
                                                          tempDoctorId = val,
                                                ),
                                                actions: [
                                                  TextButton(
                                                    onPressed:
                                                        () =>
                                                            Navigator.of(
                                                              ctx,
                                                            ).pop(),
                                                    child: const Text('Cancel'),
                                                  ),
                                                  TextButton(
                                                    onPressed: () {
                                                      if (tempDoctorId !=
                                                          null) {
                                                        selectedDoctorId =
                                                            tempDoctorId;
                                                        selectedDoctorName =
                                                            doctors.docs
                                                                .firstWhere(
                                                                  (d) =>
                                                                      d.id ==
                                                                      tempDoctorId,
                                                                )
                                                                .data()['fullName'] ??
                                                            '';
                                                        Navigator.of(ctx).pop();
                                                      }
                                                    },
                                                    child: const Text('Select'),
                                                  ),
                                                ],
                                              );
                                            },
                                          );
                                          if (selectedDoctorId != null) {
                                            // Check for existing immediate call
                                            final existingImmediate =
                                                await FirebaseFirestore.instance
                                                    .collection('video_calls')
                                                    .where(
                                                      'patientId',
                                                      isEqualTo:
                                                          _currentUser?.uid,
                                                    )
                                                    .where(
                                                      'doctorId',
                                                      isEqualTo:
                                                          selectedDoctorId,
                                                    )
                                                    .where(
                                                      'status',
                                                      isEqualTo: 'immediate',
                                                    )
                                                    .get();
                                            if (existingImmediate
                                                .docs
                                                .isNotEmpty) {
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                    'You already have an immediate video call request with this doctor.',
                                                  ),
                                                ),
                                              );
                                              setModalState(
                                                () => isSubmitting = false,
                                              );
                                              return;
                                            }
                                            await FirebaseFirestore.instance
                                                .collection('video_calls')
                                                .add({
                                                  'patientId':
                                                      _currentUser?.uid,
                                                  'patientName': _patientName,
                                                  'doctorId': selectedDoctorId,
                                                  'doctorName':
                                                      selectedDoctorName,
                                                  'status': 'immediate',
                                                  'createdAt':
                                                      FieldValue.serverTimestamp(),
                                                });
                                            Navigator.of(context).pop();
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                  'Immediate video call request sent!',
                                                ),
                                              ),
                                            );
                                          }
                                          setModalState(
                                            () => isSubmitting = false,
                                          );
                                        },
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton.icon(
                                icon: const Icon(Icons.schedule),
                                label: const Text('Schedule Video Call'),
                                onPressed:
                                    isSubmitting
                                        ? null
                                        : () async {
                                          setModalState(
                                            () => isSubmitting = true,
                                          );
                                          final doctors =
                                              await FirebaseFirestore.instance
                                                  .collection('users')
                                                  .where(
                                                    'userType',
                                                    isEqualTo: 'Doctor',
                                                  )
                                                  .get();
                                          if (doctors.docs.isEmpty) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                  'No doctors available.',
                                                ),
                                              ),
                                            );
                                            setModalState(
                                              () => isSubmitting = false,
                                            );
                                            return;
                                          }
                                          String? tempDoctorId;
                                          await showDialog(
                                            context: context,
                                            builder: (ctx) {
                                              return AlertDialog(
                                                title: const Text(
                                                  'Select Doctor',
                                                ),
                                                content: DropdownButtonFormField<
                                                  String
                                                >(
                                                  items:
                                                      doctors.docs.map((doc) {
                                                        final data = doc.data();
                                                        return DropdownMenuItem<
                                                          String
                                                        >(
                                                          value: doc.id,
                                                          child: Text(
                                                            data['fullName'] ??
                                                                '',
                                                          ),
                                                        );
                                                      }).toList(),
                                                  onChanged:
                                                      (val) =>
                                                          tempDoctorId = val,
                                                ),
                                                actions: [
                                                  TextButton(
                                                    onPressed:
                                                        () =>
                                                            Navigator.of(
                                                              ctx,
                                                            ).pop(),
                                                    child: const Text('Cancel'),
                                                  ),
                                                  TextButton(
                                                    onPressed: () {
                                                      if (tempDoctorId !=
                                                          null) {
                                                        selectedDoctorId =
                                                            tempDoctorId;
                                                        selectedDoctorName =
                                                            doctors.docs
                                                                .firstWhere(
                                                                  (d) =>
                                                                      d.id ==
                                                                      tempDoctorId,
                                                                )
                                                                .data()['fullName'] ??
                                                            '';
                                                        Navigator.of(ctx).pop();
                                                      }
                                                    },
                                                    child: const Text('Select'),
                                                  ),
                                                ],
                                              );
                                            },
                                          );
                                          if (selectedDoctorId != null) {
                                            // Pick date
                                            final pickedDate =
                                                await showDatePicker(
                                                  context: context,
                                                  initialDate: DateTime.now(),
                                                  firstDate: DateTime.now(),
                                                  lastDate: DateTime.now().add(
                                                    const Duration(days: 365),
                                                  ),
                                                );
                                            if (pickedDate == null) {
                                              setModalState(
                                                () => isSubmitting = false,
                                              );
                                              return;
                                            }
                                            scheduledDate = pickedDate;
                                            // Pick time
                                            final pickedTime =
                                                await showTimePicker(
                                                  context: context,
                                                  initialTime: TimeOfDay.now(),
                                                );
                                            if (pickedTime == null) {
                                              setModalState(
                                                () => isSubmitting = false,
                                              );
                                              return;
                                            }
                                            scheduledTime = pickedTime;
                                            // Check for existing scheduled call
                                            final scheduledStart = DateTime(
                                              scheduledDate!.year,
                                              scheduledDate!.month,
                                              scheduledDate!.day,
                                              scheduledTime!.hour,
                                              scheduledTime!.minute,
                                            );
                                            final scheduledEnd = scheduledStart
                                                .add(
                                                  const Duration(minutes: 30),
                                                );
                                            final existingScheduled =
                                                await FirebaseFirestore.instance
                                                    .collection('video_calls')
                                                    .where(
                                                      'patientId',
                                                      isEqualTo:
                                                          _currentUser?.uid,
                                                    )
                                                    .where(
                                                      'status',
                                                      isEqualTo: 'scheduled',
                                                    )
                                                    .get();
                                            bool conflict = false;
                                            for (var doc
                                                in existingScheduled.docs) {
                                              final data = doc.data();
                                              DateTime? existingStart;
                                              if (data['scheduledDateTime']
                                                  is Timestamp) {
                                                existingStart =
                                                    (data['scheduledDateTime']
                                                            as Timestamp)
                                                        .toDate();
                                              } else if (data['scheduledDateTime']
                                                  is DateTime) {
                                                existingStart =
                                                    data['scheduledDateTime'];
                                              }
                                              if (existingStart != null) {
                                                final existingEnd =
                                                    existingStart.add(
                                                      const Duration(
                                                        minutes: 30,
                                                      ),
                                                    );
                                                if (scheduledStart.isBefore(
                                                      existingEnd,
                                                    ) &&
                                                    scheduledEnd.isAfter(
                                                      existingStart,
                                                    )) {
                                                  conflict = true;
                                                  break;
                                                }
                                              }
                                            }
                                            if (conflict) {
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                    'You already have a scheduled video call that overlaps with this time.',
                                                  ),
                                                ),
                                              );
                                              setModalState(
                                                () => isSubmitting = false,
                                              );
                                              return;
                                            }
                                            await FirebaseFirestore.instance
                                                .collection('video_calls')
                                                .add({
                                                  'patientId':
                                                      _currentUser?.uid,
                                                  'patientName': _patientName,
                                                  'doctorId': selectedDoctorId,
                                                  'doctorName':
                                                      selectedDoctorName,
                                                  'status': 'scheduled',
                                                  'scheduledDateTime':
                                                      Timestamp.fromDate(
                                                        scheduledStart,
                                                      ),
                                                  'createdAt':
                                                      FieldValue.serverTimestamp(),
                                                });
                                            Navigator.of(context).pop();
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                  'Video call scheduled!',
                                                ),
                                              ),
                                            );
                                          }
                                          setModalState(
                                            () => isSubmitting = false,
                                          );
                                        },
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
            _buildDashboardCard(
              icon: Icons.call,
              title: 'My Video Calls',
              backgroundColor: Colors.white,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MyVideoCallsScreen()),
                );
              },
              iconColor: Colors.blue.shade700,
              textColor: Colors.black87,
            ),
            _buildDashboardCard(
              icon: Icons.person,
              title: 'Edit Profile',
              backgroundColor: Colors.blue.shade700,
              onTap: () {
                if (_currentUser != null) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder:
                          (_) => PatientProfileScreen(
                            patientId: _currentUser!.uid,
                          ),
                    ),
                  );
                }
              },
              iconColor: Colors.white,
              textColor: Colors.white,
            ),
            _buildDashboardCard(
              icon: Icons.book_online,
              title: 'Scheduled Appointment',
              backgroundColor: const Color.fromARGB(255, 74, 210, 25),
              onTap: () {
                if (_currentUser != null) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DoctorAppointmentsScreen(),
                    ),
                  );
                }
              },
              iconColor: Colors.white,
              textColor: Colors.white,
            ),
          ],
        ),
      ),
    );
  }
}
