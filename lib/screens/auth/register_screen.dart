import 'package:flutter/material.dart';
import 'login_screen.dart';

/// Delegates to the combined auth screen, starting on the Create Account tab.
class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) => const LoginScreen(initialTab: 1);
}
