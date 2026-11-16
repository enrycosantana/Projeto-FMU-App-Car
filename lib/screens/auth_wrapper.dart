import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/auth_service.dart';
import 'login/login_screen.dart';
import 'dashboard/dashboard_screen.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();

    return StreamBuilder<User?>(
      stream: authService.authStateChanges,
      builder: (context, snapshot) {
        // Aguarda a verificação da sessão.
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Color(0xFF0B0C0E),
            body: Center(
              child: CircularProgressIndicator(color: Color(0xFFF5A000)),
            ),
          );
        }

        // Verifica se existe um usuário autenticado.
        if (snapshot.hasData) {
          return const DashboardScreen();
        }

        // Sem usuário autenticado, apresenta o login.
        return const LoginScreen();
      },
    );
  }
}
