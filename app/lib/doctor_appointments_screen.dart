import 'package:app/appointment_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DoctorAppointmentsScreen extends StatelessWidget {
  const DoctorAppointmentsScreen({super.key});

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
                .where('doctorId', isEqualTo: user.uid)
                .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No appointments found.'));
          }
          final appointments = snapshot.data!.docs;

          // Sort in Dart
          appointments.sort((a, b) {
            final aDate = a['appointmentDate'];
            final bDate = b['appointmentDate'];
            DateTime aDt, bDt;
            if (aDate is Timestamp) {
              aDt = aDate.toDate();
            } else {
              aDt = DateTime.tryParse(aDate ?? '') ?? DateTime(1970);
            }
            if (bDate is Timestamp) {
              bDt = bDate.toDate();
            } else {
              bDt = DateTime.tryParse(bDate ?? '') ?? DateTime(1970);
            }
            return bDt.compareTo(aDt); // descending
          });

          return ListView.builder(
            itemCount: appointments.length,
            itemBuilder: (context, index) {
              final data = appointments[index].data() as Map<String, dynamic>;
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  leading: const Icon(
                    Icons.calendar_today,
                    color: Color(0xFF4e8ef7),
                  ),
                  title: Text(data['patientName'] ?? 'Patient'),
                  subtitle: Text(
                    'Date: ${data['appointmentDate'] is Timestamp ? (data['appointmentDate'] as Timestamp).toDate().toString().split(' ')[0] : data['appointmentDate'] ?? ''}\n'
                    'Time: ${data['appointmentTime'] ?? ''}\n'
                    'Reason: ${data['reason'] ?? ''}',
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder:
                            (_) => AppointmentDetailScreen(
                              appointmentId: appointments[index].id,
                              appointmentData: data,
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
