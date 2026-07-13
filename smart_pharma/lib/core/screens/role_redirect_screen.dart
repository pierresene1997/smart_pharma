import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RoleRedirectScreen extends StatelessWidget {
  const RoleRedirectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('users')
          .doc(FirebaseAuth.instance.currentUser!.uid)
          .get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final role = snapshot.data!['role'];

        if (role == 'admin') {
          return const Scaffold(
            body: Center(child: Text('Interface Admin')),
          );
        }

        if (role == 'pharmacien') {
          return const Scaffold(
            body: Center(child: Text('Interface Pharmacien')),
          );
        }

        return const Scaffold(
          body: Center(child: Text('Interface Client')),
        );
      },
    );
  }
}
