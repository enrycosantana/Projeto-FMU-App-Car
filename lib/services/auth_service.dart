import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  // Instância do Firebase Authentication.
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;

  // Retorna o usuário atualmente autenticado.
  User? get currentUser => _firebaseAuth.currentUser;

  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

  // Realiza o login com e-mail e senha.
  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) async {
    return await _firebaseAuth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  // Realiza o logout.
  Future<void> signOut() async {
    await _firebaseAuth.signOut();
  }

  // Envia um e-mail para recuperação de senha.
  Future<void> resetPassword(String email) async {
    await _firebaseAuth.sendPasswordResetEmail(email: email.trim());
  }
}
