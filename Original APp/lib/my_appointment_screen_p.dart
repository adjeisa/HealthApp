import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MyAppointmentsScreen extends StatelessWidget {
  const MyAppointmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(body: Center(child: Text('Not logged in')));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Appointments'),
        backgroundColor: const Color(0xFF4e8ef7),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream:
            FirebaseFirestore.instance
                .collection('appointments')
                .where('patientId', isEqualTo: user.uid)
                .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No appointments found.'));
          }
          final appointments = snapshot.data!.docs;

          // Sort appointments by date string (descending)
          appointments.sort((a, b) {
            final aDate =
                DateTime.tryParse(a['appointmentDate'] ?? '') ?? DateTime(1970);
            final bDate =
                DateTime.tryParse(b['appointmentDate'] ?? '') ?? DateTime(1970);
            return bDate.compareTo(aDate); // descending
          });

          return ListView.builder(
            itemCount: appointments.length,
            itemBuilder: (context, index) {
              final data = appointments[index].data() as Map<String, dynamic>;
              return Card(
                key: ValueKey(appointments[index].id),
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  leading: const Icon(
                    Icons.calendar_today,
                    color: Color(0xFF4e8ef7),
                  ),
                  title: Text(data['doctorName'] ?? 'Doctor'),
                  subtitle: Text(
                    'Date: ${data['appointmentDate'] ?? ''}\n'
                    'Time: ${data['appointmentTime'] ?? ''}\n'
                    'Specialization: ${data['specialization'] ?? ''}',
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
