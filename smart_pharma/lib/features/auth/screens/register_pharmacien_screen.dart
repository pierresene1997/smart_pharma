import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class RegisterPharmacienScreen extends StatefulWidget {
  const RegisterPharmacienScreen({super.key});

  @override
  State<RegisterPharmacienScreen> createState() =>
      _RegisterPharmacienScreenState();
}

class _RegisterPharmacienScreenState extends State<RegisterPharmacienScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _prenomController = TextEditingController();
  final TextEditingController _nomController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
  TextEditingController();

  bool _isLoading = false;
  bool _isLoadingPharmacies = true;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  List<Map<String, dynamic>> _pharmacies = [];
  String? _selectedPharmacyId;
  String? _selectedPharmacyName;

  @override
  void initState() {
    super.initState();
    _loadPharmacies();
  }

  @override
  void dispose() {
    _prenomController.dispose();
    _nomController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _loadPharmacies() async {
    try {
      final QuerySnapshot<Map<String, dynamic>> snapshot =
      await FirebaseFirestore.instance
          .collection('pharmacies')
          .where('status', isEqualTo: 'active')
          .get();

      final List<Map<String, dynamic>> pharmacies = snapshot.docs.map((doc) {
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

      if (!mounted) return;
      setState(() {
        _pharmacies = pharmacies;
        _isLoadingPharmacies = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingPharmacies = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur chargement pharmacies : $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _registerPharmacien() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedPharmacyId == null || _selectedPharmacyName == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez sélectionner une pharmacie.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final UserCredential credential =
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      final User? user = credential.user;
      if (user == null) {
        throw Exception("Utilisateur non créé.");
      }

      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'prenom': _prenomController.text.trim(),
        'nom': _nomController.text.trim(),
        'email': _emailController.text.trim(),
        'role': 'pharmacien',
        'pharmacyId': _selectedPharmacyId,
        'pharmacyName': _selectedPharmacyName,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Compte pharmacien créé avec succès')),
      );

      Navigator.pushNamedAndRemoveUntil(
        context,
        '/pharmacien-home',
            (_) => false,
      );
    } on FirebaseAuthException catch (e) {
      String message = "Une erreur est survenue.";

      switch (e.code) {
        case 'email-already-in-use':
          message = "Cet email est déjà utilisé.";
          break;
        case 'invalid-email':
          message = "Adresse email invalide.";
          break;
        case 'weak-password':
          message = "Mot de passe trop faible.";
          break;
        default:
          message = e.message ?? message;
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Erreur lors de l'inscription : $e"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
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
    final bool hasPharmacies = _pharmacies.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Inscription pharmacien"),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _prenomController,
                decoration: _inputDecoration(label: "Prénom"),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return "Veuillez saisir le prénom.";
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _nomController,
                decoration: _inputDecoration(label: "Nom"),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return "Veuillez saisir le nom.";
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: _inputDecoration(label: "Email"),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return "Veuillez saisir l'email.";
                  }
                  if (!value.contains('@')) {
                    return "Email invalide.";
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              if (_isLoadingPharmacies)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(child: CircularProgressIndicator()),
                )
              else
                DropdownButtonFormField<String>(
                  value: _selectedPharmacyId,
                  decoration: _inputDecoration(label: "Pharmacie"),
                  items: _pharmacies.map((pharmacy) {
                    return DropdownMenuItem<String>(
                      value: pharmacy['id'] as String,
                      child: Text(pharmacy['name'] as String),
                    );
                  }).toList(),
                  onChanged: !hasPharmacies
                      ? null
                      : (value) {
                    final Map<String, dynamic>? selected = _pharmacies
                        .cast<Map<String, dynamic>?>()
                        .firstWhere(
                          (p) => p?['id'] == value,
                      orElse: () => null,
                    );

                    setState(() {
                      _selectedPharmacyId = value;
                      _selectedPharmacyName =
                          selected?['name']?.toString();
                    });
                  },
                  validator: (value) {
                    if (_isLoadingPharmacies) return null;
                    if (_pharmacies.isEmpty) {
                      return 'Aucune pharmacie active trouvée.';
                    }
                    if (value == null || value.isEmpty) {
                      return "Veuillez sélectionner une pharmacie.";
                    }
                    return null;
                  },
                ),
              if (!_isLoadingPharmacies && _pharmacies.isEmpty) ...[
                const SizedBox(height: 8),
                const Text(
                  'Aucune pharmacie active disponible.',
                  style: TextStyle(color: Colors.red),
                ),
              ],
              const SizedBox(height: 14),
              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: _inputDecoration(
                  label: "Mot de passe",
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return "Veuillez saisir le mot de passe.";
                  }
                  if (value.length < 6) {
                    return "Le mot de passe doit contenir au moins 6 caractères.";
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _confirmPasswordController,
                obscureText: _obscureConfirmPassword,
                decoration: _inputDecoration(
                  label: "Confirmer le mot de passe",
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureConfirmPassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscureConfirmPassword = !_obscureConfirmPassword;
                      });
                    },
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return "Veuillez confirmer le mot de passe.";
                  }
                  if (value != _passwordController.text.trim()) {
                    return "Les mots de passe ne correspondent pas.";
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed:
                  (_isLoading || _isLoadingPharmacies || !hasPharmacies)
                      ? null
                      : _registerPharmacien,
                  child: _isLoading
                      ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                      : const Text("Créer le compte pharmacien"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}