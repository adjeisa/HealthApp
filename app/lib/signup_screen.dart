import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

import 'patient_dashboard_screen.dart';
import 'doctor_dashboard_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();

  // Patient-specific controllers
  final TextEditingController _dobController = TextEditingController();
  final TextEditingController _personalContactController =
      TextEditingController();
  final TextEditingController _emergencyContactController =
      TextEditingController();

  String _selectedUserType = 'Patient';
  String? _selectedSpecialty;
  String? _selectedGender;
  bool _isLoading = false;

  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  final List<String> _specializations = [
    'Cardiologist',
    'Dermatologist',
    'Pediatrician',
    'Psychiatrist',
    'Dentist',
    'General Practitioner',
    'Surgeon',
    'Neurologist',
    'Other',
  ];

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now.subtract(const Duration(days: 365 * 18)),
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (picked != null) {
      setState(() {
        _dobController.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  Future<void> _signUpUser() async {
    setState(() => _isLoading = true);
    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      final userData = {
        'id': cred.user!.uid,
        'fullName': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'userType': _selectedUserType,
        'createdAt': FieldValue.serverTimestamp(),
      };

      if (_selectedUserType == 'Doctor') {
        userData['specialization'] = _selectedSpecialty ?? '';
      } else {
        userData.addAll({
          'dob': _dobController.text.trim(),
          'gender': _selectedGender ?? '',
          'personalContact': _personalContactController.text.trim(),
          'emergencyContact': _emergencyContactController.text.trim(),
        });
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(cred.user!.uid)
          .set(userData);

      // If doctor, also create a document in the 'doctors' collection
      if (_selectedUserType == 'Doctor') {
        await FirebaseFirestore.instance
            .collection('doctors')
            .doc(cred.user!.uid)
            .set({
              'id': cred.user!.uid,
              'name': _nameController.text.trim(),
              'email': _emailController.text.trim(),
              'specialization': _selectedSpecialty ?? '',
              'createdAt': FieldValue.serverTimestamp(),
            });
      }

      // Explicitly log in the user after signup (redundant if already signed in, but ensures session)
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      if (!mounted) return;
      if (_selectedUserType == 'Patient') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const PatientDashboardScreen()),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const DoctorDashboardScreen()),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Signup failed: ${e.toString()}')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9FF),
      appBar: AppBar(
        backgroundColor: Colors.blue.shade800,
        title: const Text('Sign Up', style: TextStyle(color: Colors.white)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Create Account',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 30),

            // Full Name
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Full Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),

            // Email
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),

            // Password
            TextField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                labelText: 'Password',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword ? Icons.visibility_off : Icons.visibility,
                  ),
                  onPressed: () {
                    setState(() {
                      _obscurePassword = !_obscurePassword;
                    });
                  },
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Confirm Password
            TextField(
              controller: _confirmController,
              obscureText: _obscureConfirm,
              decoration: InputDecoration(
                labelText: 'Confirm Password',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscureConfirm ? Icons.visibility_off : Icons.visibility,
                  ),
                  onPressed: () {
                    setState(() {
                      _obscureConfirm = !_obscureConfirm;
                    });
                  },
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Role Dropdown
            const Text('Sign up as:', style: TextStyle(fontSize: 18)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(8),
              ),
              child: DropdownButton<String>(
                value: _selectedUserType,
                isExpanded: true,
                underline: const SizedBox(),
                items:
                    ['Patient', 'Doctor'].map((value) {
                      return DropdownMenuItem(value: value, child: Text(value));
                    }).toList(),
                onChanged: (v) {
                  setState(() {
                    _selectedUserType = v!;
                    _selectedSpecialty = null;
                  });
                },
              ),
            ),

            if (_selectedUserType == 'Doctor') ...[
              const SizedBox(height: 20),
              const Text(
                'Select Specialization:',
                style: TextStyle(fontSize: 18),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: DropdownButton<String>(
                  value: _selectedSpecialty,
                  isExpanded: true,
                  hint: const Text('Choose specialization'),
                  underline: const SizedBox(),
                  items:
                      _specializations.map((spec) {
                        return DropdownMenuItem(value: spec, child: Text(spec));
                      }).toList(),
                  onChanged: (v) => setState(() => _selectedSpecialty = v),
                ),
              ),
            ],

            if (_selectedUserType == 'Patient') ...[
              const SizedBox(height: 20),
              TextField(
                controller: _dobController,
                readOnly: true,
                decoration: InputDecoration(
                  labelText: 'Date of Birth',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.calendar_today),
                    onPressed: _pickDob,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              DropdownButtonFormField<String>(
                value: _selectedGender,
                decoration: const InputDecoration(
                  labelText: 'Gender',
                  border: OutlineInputBorder(),
                ),
                items:
                    ['Male', 'Female']
                        .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                        .toList(),
                onChanged: (v) => setState(() => _selectedGender = v),
                validator:
                    (value) => value == null ? 'Please select gender' : null,
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _personalContactController,
                decoration: const InputDecoration(
                  labelText: 'Personal Contact',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _emergencyContactController,
                decoration: const InputDecoration(
                  labelText: 'Emergency Contact',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.phone,
              ),
            ],

            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue.shade800,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed:
                    _isLoading
                        ? null
                        : () {
                          if (_nameController.text.isEmpty ||
                              _emailController.text.isEmpty ||
                              _passwordController.text.isEmpty ||
                              _confirmController.text.isEmpty ||
                              (_selectedUserType == 'Doctor' &&
                                  _selectedSpecialty == null) ||
                              (_selectedUserType == 'Patient' &&
                                  (_dobController.text.isEmpty ||
                                      _selectedGender == null ||
                                      _personalContactController.text.isEmpty ||
                                      _emergencyContactController
                                          .text
                                          .isEmpty))) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please fill all fields.'),
                              ),
                            );
                            return;
                          }
                          if (_passwordController.text !=
                              _confirmController.text) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Passwords do not match!'),
                              ),
                            );
                            return;
                          }
                          _signUpUser();
                        },
                child:
                    _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text(
                          'Sign Up',
                          style: TextStyle(color: Colors.white),
                        ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
