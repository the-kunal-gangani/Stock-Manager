abstract interface class AuthRepository {
  Future<void> signIn({required String email, required String password});

  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
  });

  Future<void> sendPasswordReset({required String email});
}

class UnconfiguredAuthRepository implements AuthRepository {
  const UnconfiguredAuthRepository();

  @override
  Future<void> signIn({required String email, required String password}) {
    throw UnsupportedError('Authentication service is not configured.');
  }

  @override
  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
  }) {
    throw UnsupportedError('Authentication service is not configured.');
  }

  @override
  Future<void> sendPasswordReset({required String email}) {
    throw UnsupportedError('Authentication service is not configured.');
  }
}
