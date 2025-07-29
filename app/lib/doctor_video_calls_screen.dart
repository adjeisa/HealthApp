import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import 'models/video_call_request.dart';

class DoctorVideoCallsScreen extends StatelessWidget {
  const DoctorVideoCallsScreen({super.key});

  Future<void> _approveCall(BuildContext context, String callId) async {
    final meetingUrl = 'https://meet.jit.si/doctor_patient_meeting_$callId';
    await FirebaseFirestore.instance
        .collection('video_calls')
        .doc(callId)
        .update({'status': 'approved', 'meetingUrl': meetingUrl});
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Call approved. Meeting link generated.')),
    );
  }

  Future<void> _rejectCall(BuildContext context, String callId) async {
    await FirebaseFirestore.instance
        .collection('video_calls')
        .doc(callId)
        .update({'status': 'rejected'});
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Call rejected.')));
  }

  Future<void> _startImmediateCall(BuildContext context, String callId) async {
    final meetingUrl = 'https://meet.jit.si/doctor_patient_meeting_$callId';
    await FirebaseFirestore.instance
        .collection('video_calls')
        .doc(callId)
        .update({'status': 'started', 'meetingUrl': meetingUrl});
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Immediate call started.')));
  }

  Future<void> _launchMeeting(String url, BuildContext context) async {
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication).catchError((
      error,
    ) {
      if (!context.mounted) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not launch video call: $error')),
      );
      return false;
    });
  }

  Future<void> _markCompleted(BuildContext context, String callId) async {
    await FirebaseFirestore.instance
        .collection('video_calls')
        .doc(callId)
        .update({'status': 'completed'});
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Call marked as completed.')));
  }

  void _showPatientRecord(BuildContext context, VideoCallRequest call) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Patient Record: ${call.patientName}'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Name: ${call.patientName}'),
                Text('Scheduled: ${call.scheduledDateTime ?? 'Immediate'}'),
                Text('Status: ${call.status}'),
                if (call.reason != null) Text('Reason: ${call.reason}'),
                if (call.additionalInfo != null)
                  Text('More Info: ${call.additionalInfo}'),
                const SizedBox(height: 16),
                const Text(
                  'Previous Prescriptions',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 8),
                FutureBuilder<QuerySnapshot>(
                  future:
                      FirebaseFirestore.instance
                          .collection('prescriptions')
                          .where('patientId', isEqualTo: call.patientId)
                          .orderBy('createdAt', descending: true)
                          .limit(5)
                          .get(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const CircularProgressIndicator();
                    }
                    if (snapshot.hasError) {
                      return Text('Error: ${snapshot.error}');
                    }
                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Text('No previous prescriptions found.');
                    }

                    final prescriptions = snapshot.data!.docs;
                    return Column(
                      children:
                          prescriptions.map((doc) {
                            final data = doc.data() as Map<String, dynamic>;
                            final createdAt = data['createdAt']?.toDate();
                            final medication = data['medication'] ?? 'N/A';
                            final doctorName = data['doctorName'] ?? 'Unknown';
                            final timesAndDosages =
                                data['timesAndDosages'] as List<dynamic>? ?? [];

                            return Card(
                              elevation: 3,
                              margin: const EdgeInsets.symmetric(vertical: 6),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      medication,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Prescribed by: $doctorName',
                                      style: const TextStyle(
                                        color: Colors.grey,
                                      ),
                                    ),
                                    Text(
                                      'Date: ${createdAt != null ? createdAt.toLocal().toString().substring(0, 16) : 'Unknown'}',
                                      style: const TextStyle(
                                        color: Colors.grey,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    const Text(
                                      'Times & Dosages:',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    ...timesAndDosages.map((entry) {
                                      final hour = entry['hour'] ?? '--';
                                      final minute = entry['minute'] ?? '--';
                                      final dosage = entry['dosage'] ?? '--';
                                      final time = TimeOfDay(
                                        hour: hour,
                                        minute: minute,
                                      );
                                      return Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 2,
                                        ),
                                        child: Text(
                                          '• ${time.format(context)} — $dosage',
                                        ),
                                      );
                                    }).toList(),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                    );
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCountColumn(
    String label,
    int count,
    Color color,
    IconData icon,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey)),
        Text(
          '$count',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(body: Center(child: Text('Not logged in')));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Video Call Requests')),
      body: StreamBuilder<QuerySnapshot>(
        stream:
            FirebaseFirestore.instance
                .collection('video_calls')
                .where('doctorId', isEqualTo: user.uid)
                .orderBy('createdAt', descending: true)
                .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No video call bookings.'));
          }
          final calls =
              snapshot.data!.docs
                  .map((doc) => VideoCallRequest.fromDoc(doc))
                  .toList();

          // Calculate summary counts
          final total = calls.length;
          final completed = calls.where((c) => c.status == 'completed').length;
          final pending =
              calls
                  .where(
                    (c) =>
                        c.status == 'pending' ||
                        c.status == 'scheduled' ||
                        c.status == 'immediate',
                  )
                  .length;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                elevation: 2,
                margin: const EdgeInsets.only(bottom: 16),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 24,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildCountColumn(
                        'Total',
                        total,
                        Colors.blue,
                        Icons.calendar_today,
                      ),
                      _buildCountColumn(
                        'Pending',
                        pending,
                        Colors.orange,
                        Icons.pending,
                      ),
                      _buildCountColumn(
                        'Completed',
                        completed,
                        Colors.green,
                        Icons.check_circle,
                      ),
                    ],
                  ),
                ),
              ),
              ...calls.map((call) {
                Color cardColor;
                Color chipColor;
                String chipLabel;
                switch (call.status) {
                  case 'pending':
                  case 'scheduled':
                    cardColor = Colors.orange.shade50;
                    chipColor = Colors.orange;
                    chipLabel = 'Pending';
                    break;
                  case 'immediate':
                    cardColor = Colors.blue.shade50;
                    chipColor = Colors.blue;
                    chipLabel = 'Immediate';
                    break;
                  case 'approved':
                  case 'started':
                    cardColor = Colors.lightBlue.shade50;
                    chipColor = Colors.lightBlue;
                    chipLabel = 'Approved';
                    break;
                  case 'completed':
                    cardColor = Colors.green.shade50;
                    chipColor = Colors.green;
                    chipLabel = 'Completed';
                    break;
                  case 'rejected':
                    cardColor = Colors.red.shade50;
                    chipColor = Colors.red;
                    chipLabel = 'Rejected';
                    break;
                  default:
                    cardColor = Colors.grey.shade100;
                    chipColor = Colors.grey;
                    chipLabel = call.status;
                }
                return Card(
                  elevation: 1,
                  margin: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  color: cardColor,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _showPatientRecord(context, call),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 18,
                        horizontal: 18,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.person,
                            color: Colors.blue,
                            size: 38,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        call.patientName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 18,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: chipColor,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        chipLabel,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  call.scheduledDateTime != null
                                      ? 'Scheduled: ${call.scheduledDateTime}'
                                      : 'Immediate',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (call.status == 'pending' ||
                                  call.status == 'scheduled') ...[
                                Tooltip(
                                  message: 'Approve',
                                  child: IconButton(
                                    icon: const Icon(
                                      Icons.check,
                                      color: Colors.green,
                                    ),
                                    onPressed:
                                        () => _approveCall(context, call.id),
                                  ),
                                ),
                                Tooltip(
                                  message: 'Reject',
                                  child: IconButton(
                                    icon: const Icon(
                                      Icons.close,
                                      color: Colors.red,
                                    ),
                                    onPressed:
                                        () => _rejectCall(context, call.id),
                                  ),
                                ),
                              ] else if (call.status == 'immediate') ...[
                                Tooltip(
                                  message: 'Start Immediate Call',
                                  child: IconButton(
                                    icon: const Icon(Icons.flash_on),
                                    onPressed:
                                        () => _startImmediateCall(
                                          context,
                                          call.id,
                                        ),
                                  ),
                                ),
                              ] else if (call.status == 'approved' ||
                                  call.status == 'started') ...[
                                Tooltip(
                                  message: 'Join Meeting',
                                  child: IconButton(
                                    icon: const Icon(Icons.video_call),
                                    onPressed:
                                        () => _launchMeeting(
                                          call.meetingUrl!,
                                          context,
                                        ),
                                  ),
                                ),
                                Tooltip(
                                  message: 'Mark Completed',
                                  child: IconButton(
                                    icon: const Icon(
                                      Icons.check_circle,
                                      color: Colors.green,
                                    ),
                                    onPressed:
                                        () => _markCompleted(context, call.id),
                                  ),
                                ),
                              ] else if (call.status == 'completed') ...[
                                Tooltip(
                                  message: 'Completed',
                                  child: const Icon(
                                    Icons.check,
                                    color: Colors.grey,
                                  ),
                                ),
                              ] else if (call.status == 'rejected') ...[
                                Tooltip(
                                  message: 'Rejected',
                                  child: const Icon(
                                    Icons.block,
                                    color: Colors.red,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}
