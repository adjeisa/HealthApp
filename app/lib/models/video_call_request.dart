import 'package:cloud_firestore/cloud_firestore.dart';

class VideoCallRequest {
  final String id;
  final String patientId;
  final String patientName;
  final String doctorId;
  final String doctorName;
  final String
  status; // pending, approved, rejected, immediate, scheduled, started, completed
  final String? meetingUrl;
   final String? reason;
    final String? additionalInfo;
  final DateTime? scheduledDateTime;
  final DateTime createdAt;

  VideoCallRequest({
    required this.id,
    required this.patientId,
    required this.patientName,
    required this.doctorId,
    required this.doctorName,
    required this.status,
    this.meetingUrl,
     this.reason,
     this.additionalInfo,
    this.scheduledDateTime,
    required this.createdAt,
  });

  factory VideoCallRequest.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return VideoCallRequest(
      id: doc.id,
      patientId: data['patientId'] ?? '',
      patientName: data['patientName'] ?? '',
      doctorId: data['doctorId'] ?? '',
      doctorName: data['doctorName'] ?? '',
      status: data['status'] ?? '',
      meetingUrl: data['meetingUrl'],
      scheduledDateTime:
          data['scheduledDateTime'] != null
              ? (data['scheduledDateTime'] is Timestamp
                  ? (data['scheduledDateTime'] as Timestamp).toDate()
                  : DateTime.tryParse(data['scheduledDateTime'].toString()))
              : null,
      createdAt:
          data['createdAt'] is Timestamp
              ? (data['createdAt'] as Timestamp).toDate()
              : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'patientId': patientId,
      'patientName': patientName,
      'doctorId': doctorId,
      'doctorName': doctorName,
      'status': status,
      'meetingUrl': meetingUrl,
      'scheduledDateTime':
          scheduledDateTime != null
              ? Timestamp.fromDate(scheduledDateTime!)
              : null,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
