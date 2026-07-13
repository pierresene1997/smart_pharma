import 'package:flutter/material.dart';
import '../../../core/style_theme.dart';
import '../../../services/auth_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _authService = AuthService();

  final TextEditingController prenomController = TextEditingController();
  final TextEditingController nomController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController adresseController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController =
  TextEditingController();

  bool isLoading = false;
  bool showPassword = false;
  bool showConfirmPassword = false;

  @override
  void dispose() {
    prenomController.dispose();
    nomController.dispose();
    phoneController.dispose();
    adresseController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (passwordController.text != confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Les mots de passe ne correspondent pas')),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      await _authService.registerUser(
        prenom: prenomController.text.trim(),
        nom: nomController.text.trim(),
        phone: phoneController.text.trim(),
        adresse: adresseController.text.trim(),
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Compte créé avec succès')),
      );

      Navigator.pop(context); // retour login
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  InputDecoration _inputDecoration(String label, {Widget? suffixIcon}) {
    return InputDecoration(
      labelText: label,
      enabledBorder: AppTheme.inputBorder(),
      focusedBorder: AppTheme.inputBorder(),
      suffixIcon: suffixIcon,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Créer un compte', style: AppTheme.title),
        centerTitle: true,
        backgroundColor: AppTheme.primaryBlue,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: prenomController,
              decoration: _inputDecoration('Prénom'),
            ),
            const SizedBox(height: 12),

            TextField(
              controller: nomController,
              decoration: _inputDecoration('Nom'),
            ),
            const SizedBox(height: 12),

            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: _inputDecoration('Numéro de téléphone'),
            ),
            const SizedBox(height: 12),

            TextField(
              controller: adresseController,
              decoration: _inputDecoration('Adresse de livraison'),
            ),
            const SizedBox(height: 12),

            TextField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: _inputDecoration('Email'),
            ),
            const SizedBox(height: 12),

            // MOT DE PASSE
            TextField(
              controller: passwordController,
              obscureText: !showPassword,
              decoration: _inputDecoration(
                'Mot de passe',
                suffixIcon: IconButton(
                  icon: Icon(
                    showPassword ? Icons.visibility : Icons.visibility_off,
                  ),
                  onPressed: () {
                    setState(() => showPassword = !showPassword);
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),

            // CONFIRMATION
            TextField(
              controller: confirmPasswordController,
              obscureText: !showConfirmPassword,
              decoration: _inputDecoration(
                'Confirmer le mot de passe',
                suffixIcon: IconButton(
                  icon: Icon(
                    showConfirmPassword
                        ? Icons.visibility
                        : Icons.visibility_off,
                  ),
                  onPressed: () {
                    setState(
                            () => showConfirmPassword = !showConfirmPassword);
                  },
                ),
              ),
            ),
            const SizedBox(height: 24),

            isLoading
                ? const CircularProgressIndicator()
                : ElevatedButton(
              style: AppTheme.primaryButton(),
              onPressed: _register,
              child: const Text(
                'Créer le compte',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
