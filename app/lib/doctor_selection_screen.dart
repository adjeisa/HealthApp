import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_auth/firebase_auth.dart';
import 'chat_with_doctor_screen.dart';

class SelectDoctorScreen extends StatelessWidget {
  const SelectDoctorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Doctor to Chat'),
        backgroundColor: const Color(0xFF4e8ef7),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('doctors').snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return const Center(child: Text('No doctors found.'));
          }
          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, idx) {
              final data = docs[idx].data() as Map<String, dynamic>;
              final isAvailable = data['available'] == true;
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: ListTile(
                  leading: Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      const Icon(
                        Icons.person,
                        color: Color(0xFF4e8ef7),
                        size: 40,
                      ),
                      CircleAvatar(
                        radius: 7,
                        backgroundColor:
                            isAvailable ? Colors.green : Colors.red,
                      ),
                    ],
                  ),
                  title: Text(data['name'] ?? 'Doctor'),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(data['specialization'] ?? ''),
                      const SizedBox(height: 2),
                      Text(
                        isAvailable ? 'Available to chat' : 'Offline',
                        style: TextStyle(
                          color: isAvailable ? Colors.green : Colors.red,
                          fontWeight: FontWeight.w500,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  enabled: true, // <-- Enable all doctors
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder:
                            (_) => ChatWithDoctorScreen(
                              doctorId: docs[idx].id,
                              doctorName: data['name'] ?? 'Doctor',
                              // patientId:
                              //     FirebaseAuth.instance.currentUser?.uid ??
                              //     '', // <-- Pass actual patientId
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
