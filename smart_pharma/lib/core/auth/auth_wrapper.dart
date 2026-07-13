import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  Widget _buildTargetScreen(String role) {
    switch (role) {
      case 'admin':
        return const _RoleRedirectScreen(routeName: '/admin-home');
      case 'pharmacien':
        return const _RoleRedirectScreen(routeName: '/pharmacien-home');
      case 'client':
      default:
        return const _RoleRedirectScreen(routeName: '/client-home');
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        final User? user = authSnapshot.data;

        if (user == null) {
          return const _RoleRedirectScreen(routeName: '/login');
        }

        return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          future: FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get(),
          builder: (context, userSnapshot) {
            if (userSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(
                  child: CircularProgressIndicator(),
                ),
              );
            }

            if (userSnapshot.hasError) {
              return Scaffold(
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'Erreur chargement profil : ${userSnapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              );
            }

            final data = userSnapshot.data?.data();

            if (data == null) {
              return const _RoleRedirectScreen(routeName: '/login');
            }

            final bool isActive = (data['isActive'] ?? true) == true;
            final String role =
            (data['role'] ?? 'client').toString().toLowerCase();

            if (!isActive) {
              FirebaseAuth.instance.signOut();
              return const _RoleRedirectScreen(routeName: '/login');
            }

            return _buildTargetScreen(role);
          },
        );
      },
    );
  }
}

class _RoleRedirectScreen extends StatefulWidget {
  final String routeName;

  const _RoleRedirectScreen({
    required this.routeName,
  });

  @override
  State<_RoleRedirectScreen> createState() => _RoleRedirectScreenState();
}

class _RoleRedirectScreenState extends State<_RoleRedirectScreen> {
  bool _navigated = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_navigated) return;
    _navigated = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(
        context,
        widget.routeName,
            (_) => false,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    String label = 'Chargement...';

    if (widget.routeName == '/login') {
      label = 'Redirection vers la connexion...';
    } else if (widget.routeName == '/client-home') {
      label = 'Redirection vers l’espace client...';
    } else if (widget.routeName == '/pharmacien-home') {
      label = 'Redirection vers l’espace pharmacien...';
    } else if (widget.routeName == '/admin-home') {
      label = 'Redirection vers l’espace admin...';
    }

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(
                label,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}