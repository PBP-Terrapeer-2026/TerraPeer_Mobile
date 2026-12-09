import '../entities/session.dart';

/// Contract the presentation layer depends on. The data layer provides the
/// real implementation; tests provide a fake one.
abstract class AuthRepository {
  /// Throws ApiException when the credentials are rejected.
  Future<Session> login({required String username, required String password});

  /// Creates an account and logs in. Throws ApiException with per-field
  /// errors (`username`, `password1`, `password2`) when the server refuses.
  Future<Session> register({
    required String username,
    required String password,
    required String passwordConfirmation,
  });

  /// Session saved from a previous launch, or null.
  Future<Session?> restoreSession();

  /// Revokes the token on the server (best effort) and forgets it locally.
  Future<void> logout();
}
