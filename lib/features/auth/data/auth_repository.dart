
import 'package:firebase_auth/firebase_auth.dart';

class AuthRepository {
  final FirebaseAuth _auth;

  AuthRepository({FirebaseAuth? auth})
      : _auth = auth ?? FirebaseAuth.instance;

  // Mendapatkan pengguna aktif.
  User? get currentUser => _auth.currentUser;

  // Memantau perubahan sesi pengguna.
  Stream<User?> get authStateChanges =>
      _auth.authStateChanges();

  // Register akun baru.
  Future<UserCredential> register({
    required String email,
    required String password,
  }) {
    return _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  // Login menggunakan email dan password.
  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) {
    return _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  // Logout pengguna.
  Future<void> signOut() {
    return _auth.signOut();
  }

  // Mengirim verifikasi email.
  Future<void> sendEmailVerification() async {
    final user = _auth.currentUser;

    if (user != null && !user.emailVerified) {
      await user.sendEmailVerification();
    }
  }

  // Mengirim email reset password.
  Future<void> resetPassword(String email) {
    return _auth.sendPasswordResetEmail(
      email: email.trim(),
    );
  }

  // Memperbarui informasi pengguna.
  Future<void> reloadUser() async {
    await _auth.currentUser?.reload();
  }
}
