import 'package:flutter/material.dart';
import '../../../core/style_theme.dart';
import 'reset_password_screen.dart';

class VerifyCodeScreen extends StatelessWidget {
  const VerifyCodeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Vérification du code',
          style: AppTheme.title,
        ),
        backgroundColor: AppTheme.primaryBlue,
        iconTheme: const IconThemeData(color: Colors.black),
        centerTitle: true,
      ),

      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Un code a été envoyé à votre adresse email.\nVeuillez le saisir ci-dessous.',
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 20),

            TextField(
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Code de vérification',
                enabledBorder: AppTheme.inputBorder(),
                focusedBorder: AppTheme.inputBorder(),
              ),
            ),

            const SizedBox(height: 24),

            ElevatedButton(
              style: AppTheme.primaryButton(),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ResetPasswordScreen(),
                  ),
                );
              },
              child: const Text(
                'Vérifier',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
