import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class PatientBookAppointmentScreen extends StatefulWidget {
  const PatientBookAppointmentScreen({super.key});

  @override
  State<PatientBookAppointmentScreen> createState() =>
      _PatientBookAppointmentScreenState();
}

class _PatientBookAppointmentScreenState
    extends State<PatientBookAppointmentScreen> {
  final _formKey = GlobalKey<FormState>();
  DateTime? _selectedDate;
  String? _selectedTime;
  String _visitType = 'hospital';
  final times = [
    '09:00 AM',
    '10:00 AM',
    '11:00 AM',
    '12:00 PM',
    '01:00 PM',
    '02:00 PM',
  ];
  List<String> _bookedTimes = [];
  List<QueryDocumentSnapshot> _userAppointments = [];

  Future<void> _fetchBookedTimes() async {
    if (_selectedDate == null) return;

    final dateOnly = DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
    );

    final snapshot =
        await FirebaseFirestore.instance
            .collection('appointments')
            .where('date', isEqualTo: Timestamp.fromDate(dateOnly))
            .get();

    setState(() {
      _bookedTimes = snapshot.docs.map((doc) => doc['time'] as String).toList();
    });
  }

  Future<void> _fetchUserAppointments() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final snapshot =
        await FirebaseFirestore.instance
            .collection('appointments')
            .where('patientId', isEqualTo: user.uid)
            .orderBy('date', descending: true)
            .get();

    setState(() {
      _userAppointments = snapshot.docs;
    });
  }

  Future<void> _cancelAppointment(String docId) async {
    await FirebaseFirestore.instance
        .collection('appointments')
        .doc(docId)
        .delete();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Appointment cancelled.')));
    await _fetchUserAppointments();
    if (_selectedDate != null) await _fetchBookedTimes();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDate == null || _selectedTime == null) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final dateOnly = DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
    );

    final isAlreadyBooked = _bookedTimes.contains(_selectedTime);
    if (isAlreadyBooked) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Time already booked. Please choose another.'),
        ),
      );
      return;
    }

    await FirebaseFirestore.instance.collection('appointments').add({
      'patientId': user.uid,
      'visitType': _visitType,
      'date': Timestamp.fromDate(dateOnly),
      'dateString': DateFormat('yyyy-MM-dd').format(dateOnly),
      'time': _selectedTime,
      'createdAt': FieldValue.serverTimestamp(),
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Appointment booked successfully')),
    );

    setState(() {
      _selectedDate = null;
      _selectedTime = null;
      _visitType = 'hospital';
    });

    await _fetchUserAppointments();
    await _fetchBookedTimes();
  }

  @override
  void initState() {
    super.initState();
    _fetchUserAppointments();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Book Appointment')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListTile(
                title: const Text('Hospital Visit'),
                leading: Radio(
                  value: 'hospital',
                  groupValue: _visitType,
                  onChanged: (value) {
                    setState(() {
                      _visitType = value!;
                    });
                  },
                ),
              ),
              ListTile(
                title: const Text('Home Visit'),
                leading: Radio(
                  value: 'home',
                  groupValue: _visitType,
                  onChanged: (value) {
                    setState(() {
                      _visitType = value!;
                    });
                  },
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 30)),
                    initialDate: _selectedDate ?? DateTime.now(),
                  );
                  if (picked != null) {
                    setState(() {
                      _selectedDate = picked;
                      _selectedTime = null;
                      _bookedTimes.clear();
                    });
                    await _fetchBookedTimes();
                  }
                },
                child: Text(
                  _selectedDate == null
                      ? 'Select Date'
                      : 'Selected: ${DateFormat.yMMMd().format(_selectedDate!)}',
                ),
              ),
              const SizedBox(height: 20),
              if (_selectedDate != null)
                Wrap(
                  spacing: 8,
                  children:
                      times.map((time) {
                        final isBooked = _bookedTimes.contains(time);
                        final isSelected = _selectedTime == time;
                        return ChoiceChip(
                          label: Text(time),
                          selected: isSelected,
                          onSelected:
                              isBooked
                                  ? null
                                  : (selected) {
                                    setState(() {
                                      _selectedTime = selected ? time : null;
                                    });
                                  },
                          backgroundColor: isBooked ? Colors.grey[300] : null,
                          labelStyle: TextStyle(
                            color: isBooked ? Colors.grey : null,
                            decoration:
                                isBooked ? TextDecoration.lineThrough : null,
                          ),
                        );
                      }).toList(),
                ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _submit,
                child: const Text('Confirm Appointment'),
              ),
              // ...removed appointments section...
            ],
          ),
        ),
      ),
    );
  }
}
