import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'noti_service.dart';

class ChatWithDoctorScreen extends StatefulWidget {
  final String doctorId;
  final String doctorName;

  const ChatWithDoctorScreen({
    super.key,
    required this.doctorId,
    required this.doctorName,
  });

  @override
  State<ChatWithDoctorScreen> createState() => _ChatWithDoctorScreenState();
}

class _ChatWithDoctorScreenState extends State<ChatWithDoctorScreen> {
  final TextEditingController _controller = TextEditingController();
  final user = FirebaseAuth.instance.currentUser;

  String get chatId => '${user!.uid}_${widget.doctorId}';

  Future<bool> _doctorExists() async {
    final doc =
        await FirebaseFirestore.instance
            .collection('doctors')
            .doc(widget.doctorId)
            .get();
    return doc.exists;
  }

  void _sendMessage() async {
    if (_controller.text.trim().isEmpty || user == null) return;
    if (!await _doctorExists()) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Doctor not found.')));
      return;
    }
    await FirebaseFirestore.instance.collection('messages').add({
      'text': _controller.text.trim(),
      'createdAt': Timestamp.now(),
      'userId': user!.uid,
      'userEmail': user!.email,
      'role': 'patient',
      'doctorId': widget.doctorId,
      'patientId': user!.uid,
    });
    // Show local notification for sent message (for demo, normally for received)
    NotiService().showNotification(
      title: 'Message sent',
      body: _controller.text.trim(),
    );
    if (!mounted) return;
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    if (user == null) {
      return const Scaffold(body: Center(child: Text('Not logged in')));
    }
    return FutureBuilder<bool>(
      future: _doctorExists(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (!snapshot.data!) {
          return const Scaffold(body: Center(child: Text('Doctor not found.')));
        }
        return Scaffold(
          appBar: AppBar(
            title: Text('Chat with ${widget.doctorName}'),
            backgroundColor: const Color(0xFF4e8ef7),
          ),
          body: Column(
            children: [
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream:
                      FirebaseFirestore.instance
                          .collection('messages')
                          .where('patientId', isEqualTo: user!.uid)
                          .where('doctorId', isEqualTo: widget.doctorId)
                          .orderBy('createdAt', descending: true)
                          .snapshots(),
                  builder: (ctx, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final docs = snapshot.data?.docs ?? [];
                    return ListView.builder(
                      reverse: true,
                      itemCount: docs.length,
                      itemBuilder: (ctx, idx) {
                        final data = docs[idx].data() as Map<String, dynamic>;
                        final isMe = data['userId'] == user?.uid;
                        return GestureDetector(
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
                          child: Align(
                            alignment:
                                isMe
                                    ? Alignment.centerRight
                                    : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.symmetric(
                                vertical: 4,
                                horizontal: 8,
                              ),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color:
                                    isMe ? Colors.blue[100] : Colors.grey[200],
                                borderRadius: BorderRadius.circular(12),
                              ),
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
      },
    );
  }
}
