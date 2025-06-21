import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'chat_with_patient_screen.dart';

class PatientSelectionScreen extends StatelessWidget {
  const PatientSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    // final userEmail = user?.email;

    // Step 1: Find the doctor's document in the doctors collection
    return FutureBuilder<QuerySnapshot>(
      future:
          FirebaseFirestore.instance
              .collection('doctors')
              .where(
                'name',
                isEqualTo: user?.displayName,
              ) // or use 'email' if available
              .get(),
      builder: (context, doctorSnapshot) {
        if (!doctorSnapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (doctorSnapshot.data!.docs.isEmpty) {
          print('Doctor record not found for user: ${user?.displayName}');
          return const Scaffold(
            body: Center(child: Text('Doctor record not found.')),
          );
        }
        final doctorDoc = doctorSnapshot.data!.docs.first;
        final doctorId = doctorDoc.id;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Select Patient to Chat'),
            backgroundColor: const Color(0xFF4e8ef7),
          ),
          body: StreamBuilder<QuerySnapshot>(
            stream:
                FirebaseFirestore.instance
                    .collection('messages')
                    .where('doctorId', isEqualTo: doctorId)
                    .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final docs = snapshot.data!.docs;

              // Group messages by patientId
              final Map<String, QueryDocumentSnapshot> latestMessageByPatient =
                  {};
              for (var doc in docs) {
                final data = doc.data() as Map<String, dynamic>;
                final patientId = data['patientId'];
                // Only keep the latest message per patient
                if (!latestMessageByPatient.containsKey(patientId) ||
                    (data['createdAt'] != null &&
                        (latestMessageByPatient[patientId]?.data()
                                    as Map<String, dynamic>)['createdAt']
                                ?.compareTo(data['createdAt']) <
                            0)) {
                  latestMessageByPatient[patientId] = doc;
                }
              }

              if (latestMessageByPatient.isEmpty) {
                return const Center(child: Text('No patient chats found.'));
              }

              final patientChats = latestMessageByPatient.values.toList();

              return ListView.builder(
                itemCount: patientChats.length,
                itemBuilder: (context, idx) {
                  final data = patientChats[idx].data() as Map<String, dynamic>;
                  final patientId = data['patientId'];
                  final chatId = '${patientId}_$doctorId';

                  return FutureBuilder<DocumentSnapshot>(
                    future:
                        FirebaseFirestore.instance
                            .collection('users')
                            .doc(patientId)
                            .get(),
                    builder: (context, userSnapshot) {
                      if (!userSnapshot.hasData) {
                        return const ListTile(
                          leading: CircularProgressIndicator(),
                          title: Text('Loading patient...'),
                        );
                      }
                      final userData =
                          userSnapshot.data!.data() as Map<String, dynamic>?;

                      final patientName = userData?['fullName'] ?? 'Unknown';
                      final lastMessage = data['text'] ?? '';

                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        child: ListTile(
                          leading: const Icon(
                            Icons.person,
                            color: Color(0xFF4e8ef7),
                          ),
                          title: Text(patientName),
                          subtitle: Text(
                            lastMessage.isNotEmpty
                                ? lastMessage
                                : 'Tap to chat',
                          ),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (_) => ChatWithPatientScreen(
                                      patientId: patientId,
                                      doctorId: doctorId,
                                    ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}
