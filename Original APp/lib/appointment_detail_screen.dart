import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AppointmentDetailScreen extends StatefulWidget {
  final String appointmentId;
  final Map<String, dynamic> appointmentData;
  const AppointmentDetailScreen({
    super.key,
    required this.appointmentId,
    required this.appointmentData,
  });

  @override
  State<AppointmentDetailScreen> createState() =>
      _AppointmentDetailScreenState();
}

class _AppointmentDetailScreenState extends State<AppointmentDetailScreen> {
  bool _isProcessing = false;
  String? _status;

  @override
  void initState() {
    super.initState();
    _status = widget.appointmentData['status'] ?? 'Scheduled';
  }

  Future<void> _updateStatus(String status) async {
    setState(() => _isProcessing = true);
    await FirebaseFirestore.instance
        .collection('appointments')
        .doc(widget.appointmentId)
        .update({'status': status});
    if (!mounted) return;
    setState(() {
      _isProcessing = false;
      _status = status;
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Appointment marked as $status.')));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.appointmentData;
    final patientId = data['patientId'];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Appointment Details'),
        backgroundColor: const Color(0xFF4e8ef7),
      ),
      body: FutureBuilder<DocumentSnapshot>(
        future:
            FirebaseFirestore.instance.collection('users').doc(patientId).get(),
        builder: (context, snapshot) {
          final patient = snapshot.data?.data() as Map<String, dynamic>? ?? {};
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              ListTile(
                leading: const Icon(Icons.person),
                title: Text(data['patientName'] ?? ''),
                subtitle: const Text('Patient Name'),
              ),
              ListTile(
                leading: const Icon(Icons.cake),
                title: Text(patient['dob'] ?? ''),
                subtitle: const Text('Date of Birth'),
              ),
              ListTile(
                leading: const Icon(Icons.wc),
                title: Text(patient['gender'] ?? ''),
                subtitle: const Text('Gender'),
              ),
              ListTile(
                leading: const Icon(Icons.phone),
                title: Text(patient['personalContact'] ?? ''),
                subtitle: const Text('Personal Contact'),
              ),
              ListTile(
                leading: const Icon(Icons.phone_in_talk),
                title: Text(patient['emergencyContact'] ?? ''),
                subtitle: const Text('Emergency Contact'),
              ),
              ListTile(
                leading: const Icon(Icons.home),
                title: Text(patient['address'] ?? ''),
                subtitle: const Text('Address'),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.calendar_today),
                title: Text(
                  data['appointmentDate'] is Timestamp
                      ? (data['appointmentDate'] as Timestamp)
                          .toDate()
                          .toString()
                          .split(' ')[0]
                      : data['appointmentDate'] ?? '',
                ),
                subtitle: const Text('Appointment Date'),
              ),
              ListTile(
                leading: const Icon(Icons.access_time),
                title: Text(data['appointmentTime'] ?? ''),
                subtitle: const Text('Appointment Time'),
              ),
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: Text(data['reason'] ?? ''),
                subtitle: const Text('Reason'),
              ),
              ListTile(
                leading: const Icon(Icons.flag),
                title: Text(_status ?? 'Scheduled'),
                subtitle: const Text('Status'),
              ),
              const SizedBox(height: 24),
              if (!_isProcessing && (_status == null || _status == 'Scheduled'))
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    ElevatedButton.icon(
                      icon: const Icon(Icons.check),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                      ),
                      onPressed: () => _updateStatus('Completed'),
                      label: const Text('Mark as Completed'),
                    ),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.cancel),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                      ),
                      onPressed: () => _updateStatus('Cancelled'),
                      label: const Text('Cancel Appointment'),
                    ),
                  ],
                )
              else if (_isProcessing)
                const Center(child: CircularProgressIndicator()),
            ],
          );
        },
      ),
    );
  }
}
