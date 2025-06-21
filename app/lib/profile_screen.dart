import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

// Add this if themeModeNotifier is not defined elsewhere:
ValueNotifier<ThemeMode> themeModeNotifier = ValueNotifier(ThemeMode.light);

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _userData;
  bool _isLoading = true;
  bool _isEditing = false;

  // Controllers for editing
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _contactController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _specializationController =
      TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final doc =
        await FirebaseFirestore.instance.collection('users').doc(uid).get();

    if (doc.exists) {
      setState(() {
        _userData = doc.data();
        _isLoading = false;
        _nameController.text = _userData?['fullName'] ?? '';
        _contactController.text = _userData?['personalContact'] ?? '';
        _addressController.text = _userData?['address'] ?? '';
        _specializationController.text = _userData?['specialization'] ?? '';
      });
    }
  }

  Future<void> _saveProfile() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final updates = {
      'fullName': _nameController.text.trim(),
      'personalContact': _contactController.text.trim(),
    };
    if (_userData?['userType'] == 'Patient') {
      updates['address'] = _addressController.text.trim();
    }
    if (_userData?['userType'] == 'Doctor') {
      updates['specialization'] = _specializationController.text.trim();
    }

    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .update(updates);
    setState(() {
      _isEditing = false;
      _userData?.addAll(updates);
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Profile updated!')));
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        backgroundColor: Colors.blue.shade800,
        actions: [
          IconButton(
            icon: Icon(_isEditing ? Icons.save : Icons.edit),
            onPressed: () {
              if (_isEditing) {
                _saveProfile();
              } else {
                setState(() => _isEditing = true);
              }
            },
          ),
        ],
      ),
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Profile Picture
                    CircleAvatar(
                      radius: 50,
                      backgroundColor: Colors.blue.shade800,
                      child: Text(
                        _userData?['fullName'] != null
                            ? _userData!['fullName'][0].toUpperCase()
                            : 'N',
                        style: const TextStyle(
                          fontSize: 40,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // User Information Card
                    Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _isEditing
                                ? TextField(
                                  controller: _nameController,
                                  decoration: const InputDecoration(
                                    labelText: 'Full Name',
                                  ),
                                )
                                : Text(
                                  "Name: ${_userData?['fullName'] ?? 'N/A'}",
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                            const SizedBox(height: 10),
                            Text(
                              "Email: ${_userData?['email'] ?? 'N/A'}",
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              "Role: ${_userData?['userType'] ?? 'N/A'}",
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            if (_userData?['userType'] == 'Doctor')
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 10),
                                  _isEditing
                                      ? TextField(
                                        controller: _specializationController,
                                        decoration: const InputDecoration(
                                          labelText: 'Specialization',
                                        ),
                                      )
                                      : Text(
                                        "Specialization: ${_userData?['specialization'] ?? 'N/A'}",
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                ],
                              ),
                            if (_userData?['userType'] == 'Patient')
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 10),
                                  _isEditing
                                      ? TextField(
                                        controller: _addressController,
                                        decoration: const InputDecoration(
                                          labelText: 'Address',
                                        ),
                                      )
                                      : Text(
                                        "Address: ${_userData?['address'] ?? 'N/A'}",
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                ],
                              ),
                            const SizedBox(height: 10),
                            _isEditing
                                ? TextField(
                                  controller: _contactController,
                                  decoration: const InputDecoration(
                                    labelText: 'Personal Contact',
                                  ),
                                  keyboardType: TextInputType.phone,
                                )
                                : Text(
                                  "Personal Contact: ${_userData?['personalContact'] ?? 'N/A'}",
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),

                    // Dark Mode Switch
                    SwitchListTile(
                      title: const Text('Dark Mode'),
                      value: Theme.of(context).brightness == Brightness.dark,
                      onChanged: (val) {
                        themeModeNotifier.value =
                            val ? ThemeMode.dark : ThemeMode.light;
                      },
                    ),

                    // Logout Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _logout,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'Logout',
                          style: TextStyle(fontSize: 18),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
    );
  }
}
