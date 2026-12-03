import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import 'dashboard/dashboard_screen.dart';
import 'login/login_screen.dart';

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  late final _auth = AuthService();
  late var _session = _auth.employeeSession;

  Future<void> _signOut() async {
    try {
      await _auth.signOut();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível sair da conta.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<bool?>(
    stream: _session,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (snapshot.hasError || snapshot.data == false) {
        return Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    snapshot.hasError
                        ? 'Não foi possível verificar sua autorização.'
                        : 'Acesso restrito a funcionários autorizados.',
                  ),
                  const SizedBox(height: 12),
                  if (snapshot.hasError)
                    TextButton(
                      onPressed: () =>
                          setState(() => _session = _auth.employeeSession),
                      child: const Text('Tentar novamente'),
                    ),
                  TextButton(
                    onPressed: _signOut,
                    child: const Text('Sair da conta'),
                  ),
                ],
              ),
            ),
          ),
        );
      }
      if (snapshot.data == true) return const DashboardScreen();
      return const LoginScreen();
    },
  );
}
