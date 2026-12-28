import 'package:firebase_auth/firebase_auth.dart';

import '../repositories/auth_repository.dart';

class AuthService implements AuthRepository {
  const AuthService();

  FirebaseAuth get _auth => FirebaseAuth.instance;

  Future<T> _withReadableErrors<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseAuthException catch (error) {
      throw AuthServiceException(_messageFor(error.code));
    }
  }

  @override
  Future<void> signIn({
    required String email,
    required String password,
  }) {
    return _withReadableErrors(() async {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
    });
  }

  Future<void> register({
    required String fullName,
    required String email,
    required String password,
  }) {
    return _withReadableErrors(() async {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw StateError('Account creation did not return a user.');
      }
      await user.updateDisplayName(fullName);
    });
  }

  @override
  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
  }) {
    return register(fullName: fullName, email: email, password: password);
  }

  Future<void> sendPasswordResetEmail({required String email}) {
    return _withReadableErrors(
      () => _auth.sendPasswordResetEmail(email: email),
    );
  }

  @override
  Future<void> sendPasswordReset({required String email}) {
    return sendPasswordResetEmail(email: email);
  }

  Future<void> signOut() {
    return _withReadableErrors(_auth.signOut);
  }

  String _messageFor(String code) {
    return switch (code) {
      'invalid-email' => 'Please enter a valid email address.',
      'user-disabled' => 'This account has been disabled.',
      'user-not-found' || 'wrong-password' || 'invalid-credential' =>
        'The email or password is incorrect.',
      'email-already-in-use' => 'An account already exists for this email.',
      'weak-password' => 'Choose a stronger password.',
      'operation-not-allowed' => 'This sign-in method is currently unavailable.',
      'too-many-requests' => 'Too many attempts. Please try again later.',
      'network-request-failed' =>
        'A network error occurred. Check your connection and try again.',
      'requires-recent-login' => 'Please sign in again before trying that.',
      _ => 'Unable to complete your request. Please try again.',
    };
  }
}

class AuthServiceException implements Exception {
  const AuthServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}
