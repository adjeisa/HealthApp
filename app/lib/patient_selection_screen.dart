import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'chat_with_patient_screen.dart';

class PatientSelectionScreen extends StatelessWidget {
  const PatientSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final doctorId = FirebaseAuth.instance.currentUser?.uid;
    if (doctorId == null) {
      return const Scaffold(body: Center(child: Text('Not logged in')));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Patient to Chat'),
        backgroundColor: const Color(0xFF4e8ef7),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('chats').snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs =
              snapshot.data!.docs.where((doc) {
                final parts = doc.id.split('_');
                return parts.length == 2 && parts[1] == doctorId;
              }).toList();
          if (docs.isEmpty) {
            return const Center(child: Text('No patient chats found.'));
          }
          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, idx) {
              final chatId = docs[idx].id;
              final patientId = chatId.split('_')[0];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: ListTile(
                  leading: const Icon(Icons.person, color: Color(0xFF4e8ef7)),
                  title: Text('Patient: $patientId'),
                  subtitle: const Text('Tap to chat'),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder:
                            (_) => ChatWithPatientScreen(
                              chatId: chatId,
                              patientId: patientId,
                            ),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
