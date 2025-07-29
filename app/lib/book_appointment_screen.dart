import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class BookAppointmentScreen extends StatefulWidget {
  const BookAppointmentScreen({super.key});

  @override
  State<BookAppointmentScreen> createState() => _BookAppointmentScreenState();
}

class _BookAppointmentScreenState extends State<BookAppointmentScreen> {
  String? _selectedDoctorId;
  String? _selectedDoctorName;
  String? _selectedSpecialization;
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;

  bool _isSubmitting = false;
  bool _isLoadingDoctors = true;
  List<Map<String, dynamic>> _doctors = [];

  @override
  void initState() {
    super.initState();
    _fetchDoctors();
  }

  Future<void> _fetchDoctors() async {
    setState(() {
      _isLoadingDoctors = true;
    });
    final query =
        await FirebaseFirestore.instance
            .collection('users')
            .where('userType', isEqualTo: 'Doctor')
            .get();
    setState(() {
      _doctors =
          query.docs
              .map(
                (doc) => {
                  'id': doc.id,
                  'name': doc['fullName'] ?? '',
                  'specialty': doc['specialization'] ?? '',
                },
              )
              .toList();
      _isLoadingDoctors = false;
    });
  }

  Future<void> _submitAppointment() async {
    if (_selectedDoctorId == null ||
        _selectedDate == null ||
        _selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please complete all fields')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final user = FirebaseAuth.instance.currentUser;

      // Get patient name from Firestore
      final userDoc =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user!.uid)
              .get();
      final patientName = userDoc.data()?['fullName'] ?? 'Unknown';

      final appointmentDate =
          "${_selectedDate!.year}-${_selectedDate!.month.toString().padLeft(2, '0')}-${_selectedDate!.day.toString().padLeft(2, '0')}";
      final appointmentTime = _selectedTime!.format(context);

      // Double-booking check
      final existing =
          await FirebaseFirestore.instance
              .collection('appointments')
              .where('doctorId', isEqualTo: _selectedDoctorId)
              .where('appointmentDate', isEqualTo: appointmentDate)
              .where('appointmentTime', isEqualTo: appointmentTime)
              .get();

      if (!mounted) return;
      if (!mounted) return;
      if (existing.docs.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'This doctor already has an appointment at the selected time.',
            ),
          ),
        );
        setState(() => _isSubmitting = false);
        return;
      }

      await FirebaseFirestore.instance.collection('appointments').add({
        'patientId': user.uid,
        'patientName': patientName,
        'doctorId': _selectedDoctorId,
        'doctorName': _selectedDoctorName,
        'specialization': _selectedSpecialization,
        'appointmentDate': appointmentDate,
        'appointmentTime': appointmentTime,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Appointment booked successfully!')),
      );

      if (!mounted) return;
      Navigator.pop(context); // Go back to Dashboard
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Booking failed: ${e.toString()}')),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _pickDate() async {
    final today = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: today,
      firstDate: today,
      lastDate: DateTime(today.year + 1),
    );

    if (date != null) setState(() => _selectedDate = date);
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (time != null) setState(() => _selectedTime = time);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Book Appointment'),
        backgroundColor: Colors.blue.shade800,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child:
            _isLoadingDoctors
                ? const Center(child: CircularProgressIndicator())
                : Column(
                  children: [
                    DropdownButtonFormField<String>(
                      decoration: const InputDecoration(
                        labelText: 'Select Doctor',
                      ),
                      value: _selectedDoctorId,
                      items:
                          _doctors.map((doc) {
                            return DropdownMenuItem<String>(
                              value: doc['id'],
                              child: Text(
                                "${doc['name']} (${doc['specialty']})",
                              ),
                            );
                          }).toList(),
                      onChanged: (val) {
                        final selected = _doctors.firstWhere(
                          (d) => d['id'] == val,
                        );
                        setState(() {
                          _selectedDoctorId = val;
                          _selectedDoctorName = selected['name'];
                          _selectedSpecialization = selected['specialty'];
                        });
                      },
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _pickDate,
                            icon: const Icon(Icons.calendar_today),
                            label: Text(
                              _selectedDate == null
                                  ? 'Select Date'
                                  : "${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}",
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _pickTime,
                            icon: const Icon(Icons.access_time),
                            label: Text(
                              _selectedTime == null
                                  ? 'Select Time'
                                  : _selectedTime!.format(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isSubmitting ? null : _submitAppointment,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue.shade800,
                        ),
                        child:
                            _isSubmitting
                                ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                                : const Text('Book Appointment'),
                      ),
                    ),
                  ],
                ),
      ),
    );
  }
}
