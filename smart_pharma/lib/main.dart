import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

// SPLASH
import 'features/splash/splash_screen.dart';

// AUTH SCREENS
import 'features/auth/screens/login_screen.dart';
import 'features/auth/screens/register_screen.dart';
import 'features/auth/screens/register_pharmacien_screen.dart';
import 'features/auth/screens/forgot_password_screen.dart';

// HOMES
import 'features/home/screens/client_home_screen.dart';
import 'features/home/screens/admin_home_screen.dart';
import 'features/pharmacien/screens/pharmacien_home_screen.dart';

// PROFILS
import 'features/client/screens/client_profile_screen.dart';
import 'features/pharmacien/screens/pharmacien_profile_screen.dart';

// THEME
import 'core/style_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const SmartPharmaApp());
}

class SmartPharmaApp extends StatelessWidget {
  const SmartPharmaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SmartPharma',
      theme: ThemeData(
        scaffoldBackgroundColor: Colors.white,
        primaryColor: AppTheme.primaryBlue,
        textTheme: const TextTheme(
          bodyMedium: TextStyle(color: AppTheme.textBlack),
        ),
      ),
      home: const SplashScreen(),
      routes: {
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/register-pharmacien': (context) => const RegisterPharmacienScreen(),
        '/forgot-password': (context) => const ForgotPasswordScreen(),
        '/client-home': (context) => const ClientHomeScreen(),
        '/admin-home': (context) => const AdminHomeScreen(),
        '/pharmacien-home': (context) => const PharmacienHomeScreen(),
        '/client-profile': (context) => const ClientProfileScreen(),
        '/pharmacien-profile': (context) => const PharmacienProfileScreen(),
      },
    );
  }
}