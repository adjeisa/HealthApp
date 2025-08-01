/*import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EmergencyAlertsScreen extends StatelessWidget {
  const EmergencyAlertsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Emergency Alerts'),
        backgroundColor: const Color(0xFFff5858),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream:
            FirebaseFirestore.instance
                .collection('emergencies')
                .orderBy('timestamp', descending: true)
                .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return const Center(child: Text('No emergency alerts.'));
          }
          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, idx) {
              final data = docs[idx].data() as Map<String, dynamic>;
              final patientName = data['patientName'] ?? 'Unknown';
              final emergencyType = data['emergencyType'] ?? 'Unknown';
              final timestamp = data['timestamp'] as Timestamp?;
              final dateStr =
                  timestamp != null
                      ? timestamp.toDate().toLocal().toString().split('.')[0]
                      : 'Unknown time';
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  leading: const Icon(Icons.warning, color: Colors.red),
                  title: Text('Patient: $patientName'),
                  subtitle: Text('Type: $emergencyType\nTime: $dateStr'),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
*/
