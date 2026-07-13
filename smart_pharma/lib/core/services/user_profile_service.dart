import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UserProfileService {
  static Future<Map<String, dynamic>?> getCurrentUserProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;

    final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
    if (!doc.exists) return null;

    return doc.data();
  }

  static String buildFullName(Map<String, dynamic>? data) {
    if (data == null) return "Client";
    final prenom = (data['prenom'] ?? '').toString().trim();
    final nom = (data['nom'] ?? '').toString().trim();
    final full = ("$prenom $nom").trim();
    return full.isEmpty ? "Client" : full;
  }

  static String getEmail(Map<String, dynamic>? data) {
    final fromDb = (data?['email'] ?? '').toString().trim();
    if (fromDb.isNotEmpty) return fromDb;
    return FirebaseAuth.instance.currentUser?.email ?? '';
  }
}