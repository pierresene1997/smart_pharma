import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class PharmacienProfileScreen extends StatefulWidget {
  const PharmacienProfileScreen({super.key});

  @override
  State<PharmacienProfileScreen> createState() =>
      _PharmacienProfileScreenState();
}

class _PharmacienProfileScreenState extends State<PharmacienProfileScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _prenomController = TextEditingController();
  final TextEditingController _nomController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;

  List<Map<String, dynamic>> _pharmacies = [];
  String? _selectedPharmacyId;
  String? _selectedPharmacyName;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _prenomController.dispose();
    _nomController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    try {
      final User? user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception("Utilisateur non connecté.");
      }

      final DocumentSnapshot<Map<String, dynamic>> userDoc =
      await FirebaseFirestore.instance.collection('users').doc(user.uid).get();

      final QuerySnapshot<Map<String, dynamic>> pharmaciesSnap =
      await FirebaseFirestore.instance
          .collection('pharmacies')
          .where('status', isEqualTo: 'active')
          .get();

      final Map<String, dynamic>? userData = userDoc.data();
      if (userData == null) {
        throw Exception("Profil introuvable.");
      }

      final List<Map<String, dynamic>> pharmacies = pharmaciesSnap.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'name': (data['name'] ?? '').toString(),
        };
      }).where((item) {
        return (item['name'] as String).trim().isNotEmpty;
      }).toList();

      pharmacies.sort((a, b) {
        final String nameA = (a['name'] as String).toLowerCase();
        final String nameB = (b['name'] as String).toLowerCase();
        return nameA.compareTo(nameB);
      });

      _prenomController.text = (userData['prenom'] ?? '').toString();
      _nomController.text = (userData['nom'] ?? '').toString();
      _emailController.text = (userData['email'] ?? user.email ?? '').toString();

      final String? savedPharmacyId = userData['pharmacyId']?.toString();
      final String? savedPharmacyName = userData['pharmacyName']?.toString();

      final bool existsInList = pharmacies.any(
            (p) => p['id'].toString() == (savedPharmacyId ?? ''),
      );

      _selectedPharmacyId = existsInList ? savedPharmacyId : null;
      _selectedPharmacyName = existsInList ? savedPharmacyName : null;

      if (!mounted) return;
      setState(() {
        _pharmacies = pharmacies;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur chargement profil : $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    final User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    if (_selectedPharmacyId == null || _selectedPharmacyName == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez sélectionner une pharmacie.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final String newEmail = _emailController.text.trim();

      if (newEmail != user.email) {
        await user.verifyBeforeUpdateEmail(newEmail);
      }

      await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
        'prenom': _prenomController.text.trim(),
        'nom': _nomController.text.trim(),
        'email': newEmail,
        'pharmacyId': _selectedPharmacyId,
        'pharmacyName': _selectedPharmacyName,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      setState(() => _isSaving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Profil mis à jour avec succès. Vérifiez votre email si l'adresse a changé.",
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur mise à jour profil : $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _logout() async {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur déconnexion : $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  InputDecoration _inputDecoration({
    required String label,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Colors.blue),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Colors.blue, width: 1.5),
      ),
      suffixIcon: suffixIcon,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Profil pharmacien'),
        ),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil pharmacien'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const CircleAvatar(
                radius: 38,
                child: Icon(Icons.person, size: 42),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _prenomController,
                decoration: _inputDecoration(label: 'Prénom'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Veuillez saisir le prénom.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _nomController,
                decoration: _inputDecoration(label: 'Nom'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Veuillez saisir le nom.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: _inputDecoration(label: 'Email'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return "Veuillez saisir l'email.";
                  }
                  if (!value.contains('@')) {
                    return 'Email invalide.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: _selectedPharmacyId,
                decoration: _inputDecoration(label: 'Pharmacie'),
                items: _pharmacies.map((pharmacy) {
                  return DropdownMenuItem<String>(
                    value: pharmacy['id'] as String,
                    child: Text(pharmacy['name'] as String),
                  );
                }).toList(),
                onChanged: (value) {
                  final Map<String, dynamic>? selected = _pharmacies
                      .cast<Map<String, dynamic>?>()
                      .firstWhere(
                        (p) => p?['id'] == value,
                    orElse: () => null,
                  );

                  setState(() {
                    _selectedPharmacyId = value;
                    _selectedPharmacyName = selected?['name']?.toString();
                  });
                },
                validator: (value) {
                  if (_pharmacies.isEmpty) {
                    return 'Aucune pharmacie active trouvée.';
                  }
                  if (value == null || value.isEmpty) {
                    return 'Veuillez sélectionner une pharmacie.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 22),
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: (_isSaving || _pharmacies.isEmpty) ? null : _saveProfile,
                  icon: _isSaving
                      ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                      : const Icon(Icons.save),
                  label: Text(_isSaving ? 'Enregistrement...' : 'Enregistrer'),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: _logout,
                  icon: const Icon(Icons.logout),
                  label: const Text('Déconnexion'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}