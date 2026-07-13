import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;

  Future<void> registerUser({
    required String prenom,
    required String nom,
    required String phone,
    required String adresse,
    required String email,
    required String password,
  }) async {
    try {
      UserCredential userCredential =
      await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final uid = userCredential.user!.uid;

      await _firestore.collection('users').doc(uid).set({
        'prenom': prenom,
        'nom': nom,
        'phone': phone,
        'adresse': adresse,
        'email': email,
        'role': 'client',
        'isActive': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseAuthException catch (e) {
      throw Exception(_firebaseRegisterError(e));
    }
  }

  Future<Map<String, dynamic>> loginUser({
    required String email,
    required String password,
  }) async {
    try {
      UserCredential userCredential =
      await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final uid = userCredential.user!.uid;

      final doc = await _firestore.collection('users').doc(uid).get();
      final data = doc.data();

      if (data == null) {
        await _auth.signOut();
        return {
          'success': false,
          'message': 'Profil utilisateur introuvable',
        };
      }

      final bool isActive = (data['isActive'] ?? true) == true;

      if (!isActive) {
        await _auth.signOut();
        return {
          'success': false,
          'message': 'Ce compte a été désactivé. Veuillez contacter l’administrateur.',
        };
      }

      return {
        'success': true,
        'role': data['role'] ?? 'client',
      };
    } on FirebaseAuthException catch (e) {
      return {
        'success': false,
        'message': _firebaseLoginError(e),
      };
    }
  }

  Future<Map<String, dynamic>?> getUserData() async {
    final user = _auth.currentUser;

    if (user == null) return null;

    final doc = await _firestore.collection('users').doc(user.uid).get();

    return doc.data();
  }

  Future<void> logout() async {
    await _auth.signOut();
  }

  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw Exception(_firebaseResetError(e));
    }
  }

  String _firebaseRegisterError(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'Cet email est déjà utilisé';
      case 'weak-password':
        return 'Mot de passe trop faible';
      case 'invalid-email':
        return 'Email invalide';
      default:
        return 'Erreur lors de la création du compte';
    }
  }

  String _firebaseLoginError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'Aucun compte associé à cet email';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Identifiants incorrects';
      case 'invalid-email':
        return 'Email invalide';
      default:
        return 'Erreur de connexion';
    }
  }

  String _firebaseResetError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'Cet email n’existe pas';
      case 'invalid-email':
        return 'Email invalide';
      default:
        return 'Impossible de réinitialiser le mot de passe';
    }
  }
}