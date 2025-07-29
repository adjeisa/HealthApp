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
            return Center(child: Text('Error: \\${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No video call requests.'));
          }
          final calls =
              snapshot.data!.docs
                  .map((doc) => VideoCallRequest.fromDoc(doc))
                  .toList();
          return ListView.builder(
            itemCount: calls.length,
            itemBuilder: (context, idx) {
              final call = calls[idx];
              final isImmediate = call.status == 'immediate';
              final isPending =
                  call.status == 'pending' || call.status == 'scheduled';
              final isApproved =
                  call.status == 'approved' || call.status == 'started';
              final isRejected = call.status == 'rejected';
              final isCompleted = call.status == 'completed';
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  leading: Icon(
                    isImmediate ? Icons.flash_on : Icons.schedule,
                    color: Colors.blue,
                  ),
                  title: Text(call.patientName),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isImmediate
                            ? 'Immediate call request'
                            : 'Scheduled: \\${call.scheduledDateTime != null ? call.scheduledDateTime.toString() : ''}',
                      ),
                      Text('Status: \\${call.status}'),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isPending && !isImmediate) ...[
                        ElevatedButton(
                          onPressed: () => _approveCall(context, call.id),
                          child: const Text('Approve'),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () => _rejectCall(context, call.id),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                          ),
                          child: const Text('Reject'),
                        ),
                      ] else if (isImmediate && !isApproved) ...[
                        ElevatedButton(
                          onPressed:
                              () => _startImmediateCall(context, call.id),
                          child: const Text('Start'),
                        ),
                      ] else if (call.meetingUrl != null &&
                          (isApproved || call.status == 'started')) ...[
                        ElevatedButton(
                          onPressed:
                              () => _launchMeeting(call.meetingUrl!, context),
                          child: const Text('Join'),
                        ),
                        const SizedBox(width: 8),
                        if (!isCompleted)
                          ElevatedButton(
                            onPressed: () => _markCompleted(context, call.id),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                            ),
                            child: const Text('Complete'),
                          ),
                      ] else if (isRejected) ...[
                        const Text(
                          'Rejected',
                          style: TextStyle(color: Colors.red),
                        ),
                      ] else if (isCompleted) ...[
                        const Text(
                          'Completed',
                          style: TextStyle(color: Colors.green),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
