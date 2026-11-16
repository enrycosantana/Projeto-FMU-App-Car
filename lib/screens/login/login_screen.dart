import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/constants/app_colors.dart';
import '../../services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Controladores dos campos de texto.
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  // Serviço de autenticação.
  final AuthService _authService = AuthService();

  // Controla o estado de carregamento do botão.
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Realiza o login no Firebase.
  Future<void> _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    // Verifica se os campos foram preenchidos.
    if (email.isEmpty || password.isEmpty) {
      _showMessage('Preencha o e-mail e a senha.');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await _authService.signIn(email: email, password: password);

      if (!mounted) return;

      _showMessage('Login realizado com sucesso!');

      // O redirecionamento para o Dashboard será implementado
      // depois que validarmos o funcionamento da autenticação.
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;

      String message;

      switch (error.code) {
        case 'invalid-email':
          message = 'O formato do e-mail é inválido.';
          break;

        case 'user-not-found':
          message = 'Nenhum usuário encontrado com esse e-mail.';
          break;

        case 'wrong-password':
          message = 'A senha informada está incorreta.';
          break;

        case 'invalid-credential':
          message = 'E-mail ou senha incorretos.';
          break;

        case 'user-disabled':
          message = 'Esta conta foi desativada.';
          break;

        case 'too-many-requests':
          message = 'Muitas tentativas. Tente novamente mais tarde.';
          break;

        default:
          message = 'Não foi possível realizar o login. Tente novamente.';
      }

      _showMessage(message);
    } catch (error) {
      if (!mounted) return;

      _showMessage('Ocorreu um erro inesperado. Tente novamente.');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Envia o e-mail de recuperação de senha.
  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();

    if (email.isEmpty) {
      _showMessage('Informe seu e-mail para recuperar a senha.');
      return;
    }

    try {
      await _authService.resetPassword(email);

      if (!mounted) return;

      _showMessage('E-mail de recuperação enviado!');
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;

      if (error.code == 'invalid-email') {
        _showMessage('O formato do e-mail é inválido.');
      } else {
        _showMessage('Não foi possível enviar o e-mail de recuperação.');
      }
    } catch (error) {
      if (!mounted) return;

      _showMessage('Ocorreu um erro inesperado.');
    }
  }

  // Exibe mensagens na tela.
  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppColors.surfaceSecondary,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(color: AppColors.background),
        child: Stack(
          children: [
            Positioned(
              top: 60,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  width: 130,
                  height: 130,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.primary.withValues(alpha: 0.15),
                        AppColors.primary.withValues(alpha: 0.03),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.25, 0.45],
                      radius: 1.5,
                    ),
                  ),
                ),
              ),
            ),

            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 30,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset(
                        'assets/ironclad_logo.png',
                        width: 180,
                        height: 100,
                      ),

                      const SizedBox(height: 18),

                      const Text(
                        'Bem-Vindo',
                        style: TextStyle(
                          fontSize: 30,
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.2,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        'Acesse sua conta',
                        style: TextStyle(
                          fontSize: 18,
                          color: AppColors.textPrimary.withValues(alpha: 0.72),
                        ),
                      ),

                      const SizedBox(height: 40),

                      _buildTextField(
                        hint: 'E-mail',
                        icon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        controller: _emailController,
                      ),

                      const SizedBox(height: 14),

                      _buildTextField(
                        hint: 'Senha',
                        icon: Icons.lock_outline_rounded,
                        obscureText: true,
                        controller: _passwordController,
                      ),

                      const SizedBox(height: 8),

                      SizedBox(
                        width: 320,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _isLoading ? null : _resetPassword,
                            child: const Text(
                              'Esqueci minha senha',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      SizedBox(
                        width: 280,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _login,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.black,
                            disabledBackgroundColor: AppColors.secondary,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.black,
                                  ),
                                )
                              : const Text(
                                  'ENTRAR',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    bool obscureText = false,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return SizedBox(
      width: 320,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
              borderRadius: BorderRadius.circular(16),
            ),
            child: TextField(
              controller: controller,
              obscureText: obscureText,
              keyboardType: keyboardType,
              style: const TextStyle(color: Colors.white),
              cursorColor: AppColors.primary,
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 15,
                ),
                filled: true,
                fillColor: Colors.transparent,
                hintText: hint,
                hintStyle: TextStyle(
                  color: Colors.white.withValues(alpha: 0.50),
                ),
                prefixIcon: Icon(
                  icon,
                  size: 18,
                  color: Colors.white.withValues(alpha: 0.70),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                    color: AppColors.primary,
                    width: 1.4,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
