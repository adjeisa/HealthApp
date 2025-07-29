import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PatientProfileScreen extends StatelessWidget {
  final String patientId;
  const PatientProfileScreen({super.key, required this.patientId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Patient Profile'),
        backgroundColor: Colors.blue.shade800,
      ),
      body: FutureBuilder<DocumentSnapshot>(
        future:
            FirebaseFirestore.instance.collection('users').doc(patientId).get(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.data!.exists) {
            return const Center(child: Text('Patient record not found.'));
          }
          final data = snapshot.data!.data() as Map<String, dynamic>;
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Center(
                child: CircleAvatar(
                  radius: 40,
                  backgroundColor: Colors.blue.shade800,
                  child: Text(
                    (data['fullName'] ?? 'P')[0].toUpperCase(),
                    style: const TextStyle(fontSize: 36, color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: const Icon(Icons.person),
                title: Text(data['fullName'] ?? ''),
                subtitle: const Text('Full Name'),
              ),
              ListTile(
                leading: const Icon(Icons.cake),
                title: Text(data['dob'] ?? ''),
                subtitle: const Text('Date of Birth'),
              ),
              ListTile(
                leading: const Icon(Icons.wc),
                title: Text(data['gender'] ?? ''),
                subtitle: const Text('Gender'),
              ),
              ListTile(
                leading: const Icon(Icons.phone),
                title: Text(data['personalContact'] ?? ''),
                subtitle: const Text('Personal Contact'),
              ),
              ListTile(
                leading: const Icon(Icons.phone_in_talk),
                title: Text(data['emergencyContact'] ?? ''),
                subtitle: const Text('Emergency Contact'),
              ),
              ListTile(
                leading: const Icon(Icons.home),
                title: Text(data['address'] ?? ''),
                subtitle: const Text('Address'),
              ),
            ],
          );
        },
      ),
    );
  }
}
