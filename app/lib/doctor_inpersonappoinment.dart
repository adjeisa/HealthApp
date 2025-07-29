import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class DoctorAppointmentsScreen extends StatefulWidget {
  const DoctorAppointmentsScreen({super.key});

  @override
  State<DoctorAppointmentsScreen> createState() =>
      _DoctorAppointmentsScreenState();
}

class _DoctorAppointmentsScreenState extends State<DoctorAppointmentsScreen> {
  Future<void> _markAsDone(String docId) async {
    await FirebaseFirestore.instance
        .collection('appointments')
        .doc(docId)
        .update({'status': 'done'});

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Appointment marked as done.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Doctor Appointments')),
      body: StreamBuilder<QuerySnapshot>(
        stream:
            FirebaseFirestore.instance
                .collection('appointments')
                .orderBy('date', descending: false)
                .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No appointments found.'));
          }
          final appointments = snapshot.data!.docs;
          return ListView.builder(
            itemCount: appointments.length,
            itemBuilder: (context, index) {
              final doc = appointments[index];
              final data = doc.data() as Map<String, dynamic>;
              final date = (data['date'] as Timestamp).toDate();
              final status = data['status'] ?? 'pending';
              final visitType =
                  data['visitType']?.toString().toLowerCase() ?? 'facility';

              IconData visitIcon =
                  visitType == 'home' ? Icons.home : Icons.local_hospital;

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: ListTile(
                  leading: Icon(
                    status == 'done'
                        ? Icons.check_circle
                        : Icons.pending_actions,
                    color: status == 'done' ? Colors.green : Colors.orange,
                  ),
                  title: Row(
                    children: [
                      Icon(visitIcon, color: Colors.blueAccent),
                      const SizedBox(width: 8),
                      Text(
                        '${toBeginningOfSentenceCase(visitType)} Visit',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  subtitle: Text(
                    '${DateFormat.yMMMd().format(date)} at ${data['time']}',
                  ),
                  trailing:
                      status != 'done'
                          ? IconButton(
                            icon: const Icon(Icons.check, color: Colors.green),
                            onPressed: () => _markAsDone(doc.id),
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
