import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'models/video_call_request.dart';
import 'package:url_launcher/url_launcher.dart';

class MyVideoCallsScreen extends StatelessWidget {
  const MyVideoCallsScreen({super.key});

  Future<void> _joinCall(BuildContext context, String meetingUrl) async {
    final uri = Uri.parse(meetingUrl);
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

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(body: Center(child: Text('Not logged in')));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('My Video Calls')),
      body: StreamBuilder<QuerySnapshot>(
        stream:
            FirebaseFirestore.instance
                .collection('video_calls')
                .where('patientId', isEqualTo: user.uid)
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
              final isApproved =
                  call.status == 'approved' || call.status == 'started';
              final isCompleted = call.status == 'completed';
              final isRejected = call.status == 'rejected';
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  leading: Icon(
                    call.status == 'immediate'
                        ? Icons.flash_on
                        : Icons.schedule,
                    color: Colors.blue,
                  ),
                  title: Text(call.doctorName),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        call.status == 'immediate'
                            ? 'Immediate call'
                            : 'Scheduled: \\${call.scheduledDateTime != null ? call.scheduledDateTime.toString() : ''}',
                      ),
                      Text('Status: \\${call.status}'),
                    ],
                  ),
                  trailing:
                      isApproved && call.meetingUrl != null && !isCompleted
                          ? ElevatedButton(
                            onPressed:
                                () => _joinCall(context, call.meetingUrl!),
                            child: const Text('Join'),
                          )
                          : isCompleted
                          ? const Text(
                            'Completed',
                            style: TextStyle(color: Colors.green),
                          )
                          : isRejected
                          ? const Text(
                            'Rejected',
                            style: TextStyle(color: Colors.red),
                          )
                          : null,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
