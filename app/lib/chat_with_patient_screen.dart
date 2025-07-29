import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'noti_service.dart';

class ChatWithPatientScreen extends StatefulWidget {
  final String patientId;
  final String doctorId;

  const ChatWithPatientScreen({
    super.key,
    required this.patientId,
    required this.doctorId,
  });

  @override
  State<ChatWithPatientScreen> createState() => _ChatWithPatientScreenState();
}

class _ChatWithPatientScreenState extends State<ChatWithPatientScreen> {
  final TextEditingController _controller = TextEditingController();
  final user = FirebaseAuth.instance.currentUser;

  void _sendMessage() async {
    if (_controller.text.trim().isEmpty || user == null) return;
    await FirebaseFirestore.instance.collection('messages').add({
      'text': _controller.text.trim(),
      'createdAt': Timestamp.now(),
      'userId': user!.uid, // sender's id (doctor)
      'doctorId': widget.doctorId,
      'patientId': widget.patientId,
      'role': 'doctor',
    });
    // Show local notification for sent message (for demo, normally for received)
    NotiService().showNotification(
      title: 'Message sent',
      body: _controller.text.trim(),
    );
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chat with Patient'),
        backgroundColor: const Color(0xFF4e8ef7),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream:
                  FirebaseFirestore.instance
                      .collection('messages')
                      .where('doctorId', isEqualTo: widget.doctorId)
                      .where('patientId', isEqualTo: widget.patientId)
                      .orderBy('createdAt', descending: true)
                      .snapshots(),
              builder: (ctx, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data!.docs;
                return ListView.builder(
                  reverse: true,
                  itemCount: docs.length,
                  itemBuilder: (ctx, idx) {
                    final data = docs[idx].data() as Map<String, dynamic>;
                    final isMe = data['userId'] == user?.uid;
                    return Align(
                      alignment:
                          isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(
                          vertical: 4,
                          horizontal: 8,
                        ),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isMe ? Colors.blue[100] : Colors.grey[200],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: GestureDetector(
                          onLongPress: () {
                            showModalBottomSheet(
                              context: context,
                              builder: (ctx) {
                                return SafeArea(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      ListTile(
                                        leading: Icon(
                                          Icons.delete,
                                          color: Colors.red,
                                        ),
                                        title: Text('Delete Message'),
                                        onTap: () async {
                                          Navigator.pop(ctx);
                                          await FirebaseFirestore.instance
                                              .collection('messages')
                                              .doc(docs[idx].id)
                                              .delete();
                                        },
                                      ),
                                      ListTile(
                                        leading: Icon(Icons.cancel),
                                        title: Text('Cancel'),
                                        onTap: () => Navigator.pop(ctx),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            );
                          },
                          child: Text(data['text'] ?? ''),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      hintText: 'Type your message...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.send, color: Color(0xFF4e8ef7)),
                  onPressed: _sendMessage,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
