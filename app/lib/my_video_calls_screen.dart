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
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
            itemBuilder: (context, idx) {
              final call = calls[idx];
              Color cardColor;
              switch (call.status) {
                case 'pending':
                case 'scheduled':
                  cardColor = Colors.orange.shade50;
                  break;
                case 'immediate':
                  cardColor = Colors.blue.shade50;
                  break;
                case 'approved':
                case 'started':
                  cardColor = Colors.lightBlue.shade50;
                  break;
                case 'completed':
                  cardColor = Colors.green.shade50;
                  break;
                case 'rejected':
                  cardColor = Colors.red.shade50;
                  break;
                default:
                  cardColor = Colors.grey.shade100;
              }
              Widget trailingWidget;
              if ((call.status == 'approved' || call.status == 'started') &&
                  call.meetingUrl != null) {
                trailingWidget = ElevatedButton(
                  onPressed: () => _joinCall(context, call.meetingUrl!),
                  child: const Text('Join'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 8,
                    ),
                    textStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                );
              } else if (call.status == 'completed') {
                trailingWidget = const Text(
                  'Completed',
                  style: TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                  ),
                );
              } else if (call.status == 'rejected') {
                trailingWidget = const Text(
                  'Rejected',
                  style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                );
              } else if (call.status == 'pending' ||
                  call.status == 'scheduled') {
                trailingWidget = const Text(
                  'Pending',
                  style: TextStyle(
                    color: Colors.orange,
                    fontWeight: FontWeight.bold,
                  ),
                );
              } else {
                trailingWidget = const SizedBox.shrink();
              }
              return Card(
                elevation: 1,
                margin: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                color: cardColor,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 18,
                    horizontal: 18,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        call.status == 'immediate'
                            ? Icons.flash_on
                            : Icons.schedule,
                        color: Colors.blue,
                        size: 34,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              call.doctorName,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              call.status == 'immediate'
                                  ? 'Immediate call'
                                  : 'Scheduled: ${call.scheduledDateTime != null ? call.scheduledDateTime.toString() : ''}',
                              style: const TextStyle(
                                fontSize: 14,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (trailingWidget != null) trailingWidget,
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
