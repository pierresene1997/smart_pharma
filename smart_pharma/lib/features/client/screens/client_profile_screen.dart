import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ClientProfileScreen extends StatefulWidget {
  const ClientProfileScreen({super.key});

  @override
  State<ClientProfileScreen> createState() => _ClientProfileScreenState();
}

class _ClientProfileScreenState extends State<ClientProfileScreen> {
  bool _isLoading = true;
  bool _isSaving = false;

  final _prenomCtrl = TextEditingController();
  final _nomCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _adresseCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();

  // Un seul champ éditable à la fois
  String _editingField = ''; // 'prenom' | 'nom' | 'phone' | 'adresse' | 'email' | ''

  String _initialEmail = '';

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _prenomCtrl.dispose();
    _nomCtrl.dispose();
    _phoneCtrl.dispose();
    _adresseCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.black),
    );
  }

  Future<void> _loadProfile() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final authEmail = (user.email ?? '').trim();

      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      final data = doc.data();

      _prenomCtrl.text = (data?['prenom'] ?? '').toString();
      _nomCtrl.text = (data?['nom'] ?? '').toString();
      _phoneCtrl.text = (data?['phone'] ?? '').toString();
      _adresseCtrl.text = (data?['adresse'] ?? '').toString();

      final firestoreEmail = (data?['email'] ?? '').toString().trim();
      _initialEmail = firestoreEmail.isNotEmpty ? firestoreEmail : authEmail;
      _emailCtrl.text = _initialEmail;

      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _editingField = '';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _snack("Erreur chargement profil");
    }
  }

  bool _isEditing(String field) => _editingField == field;

  void _toggleEdit(String field) {
    if (_isSaving) return;
    setState(() {
      _editingField = (_editingField == field) ? '' : field;
    });
  }

  Future<void> _saveProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final prenom = _prenomCtrl.text.trim();
    final nom = _nomCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();
    final adresse = _adresseCtrl.text.trim();
    final newEmail = _emailCtrl.text.trim();

    if (prenom.isEmpty || nom.isEmpty) {
      _snack("Prénom et nom sont obligatoires.");
      return;
    }

    setState(() => _isSaving = true);

    try {
      if (newEmail.isNotEmpty && newEmail != _initialEmail) {
        await user.verifyBeforeUpdateEmail(newEmail);
        _initialEmail = newEmail;
      }

      await FirebaseFirestore.instance.collection('users').doc(user.uid).set(
        {
          'prenom': prenom,
          'nom': nom,
          'phone': phone,
          'adresse': adresse,
          'email': newEmail.isNotEmpty ? newEmail : _initialEmail,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _editingField = '';
      });

      _emailCtrl.text = newEmail.isNotEmpty ? newEmail : _initialEmail;

      final authEmail = (user.email ?? '').trim();
      if (newEmail.isNotEmpty && newEmail != authEmail) {
        _snack("Profil enregistré. Confirme le changement via l’email reçu.");
      } else {
        _snack("Profil enregistré.");
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);

      final msg = e.toString().toLowerCase();
      if (msg.contains('requires-recent-login')) {
        _snack("Pour modifier l’email, reconnecte-toi puis réessaie.");
      } else {
        _snack("Erreur sauvegarde profil");
      }
    }
  }

  Widget _fieldCard({
    required String label,
    required TextEditingController controller,
    required String fieldKey,
    TextInputType keyboardType = TextInputType.text,
  }) {
    final editing = _isEditing(fieldKey);

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: TextField(
          controller: controller,
          enabled: !_isSaving, // ✅ garde actif pour que le crayon marche
          readOnly: !editing,  // ✅ bloque l’édition tant que crayon non activé
          showCursor: editing,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              tooltip: editing ? "Valider" : "Modifier",
              onPressed: _isSaving ? null : () => _toggleEdit(fieldKey),
              icon: Icon(editing ? Icons.check : Icons.edit),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fullName = ("${_prenomCtrl.text} ${_nomCtrl.text}").trim();

    return Scaffold(
      appBar: AppBar(title: const Text("Mon Profil")),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              if (fullName.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 10),
                  child: Text(
                    fullName,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      _fieldCard(label: "Prénom", controller: _prenomCtrl, fieldKey: 'prenom'),
                      _fieldCard(label: "Nom", controller: _nomCtrl, fieldKey: 'nom'),
                      _fieldCard(
                        label: "Téléphone",
                        controller: _phoneCtrl,
                        fieldKey: 'phone',
                        keyboardType: TextInputType.phone,
                      ),
                      _fieldCard(label: "Adresse", controller: _adresseCtrl, fieldKey: 'adresse'),
                      _fieldCard(
                        label: "Email",
                        controller: _emailCtrl,
                        fieldKey: 'email',
                        keyboardType: TextInputType.emailAddress,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveProfile,
                  child: _isSaving
                      ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                      : const Text("Enregistrer"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}