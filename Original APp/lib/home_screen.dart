import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  final String userType;

  const HomeScreen({super.key, required this.userType});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Welcome $userType')),
      body: Center(
        child: Text(
          'Hello, $userType! You are now logged in.',
          style: const TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}
