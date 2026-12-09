import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';

/// Talks to the Django account endpoints:
///   POST /api/v1/auth/token/     log in, returns a token
///   POST /api/v1/auth/register/  create an account, returns a token
///   POST /api/v1/auth/logout/    delete the token on the server
class AuthRemoteDataSource {
  final ApiClient _api;

  const AuthRemoteDataSource(this._api);

  Future<String> obtainToken({
    required String username,
    required String password,
  }) async {
    final json = await _api.post(
      '/auth/token/',
      body: {'username': username, 'password': password},
      authenticated: false,
    );
    final token = json is Map<String, dynamic> ? json['token'] : null;
    if (token is! String || token.isEmpty) {
      throw const ApiException(
        message: 'Respons login dari server tidak valid.',
      );
    }
    return token;
  }

  /// Creates the account; the server applies the same password rules as the
  /// website's sign-up form and answers with per-field errors when it refuses.
  Future<String> register({
    required String username,
    required String password,
    required String passwordConfirmation,
  }) async {
    final json = await _api.post(
      '/auth/register/',
      body: {
        'username': username,
        'password1': password,
        'password2': passwordConfirmation,
      },
      authenticated: false,
    );
    final token = json is Map<String, dynamic> ? json['token'] : null;
    if (token is! String || token.isEmpty) {
      throw const ApiException(
        message: 'Respons pendaftaran dari server tidak valid.',
      );
    }
    return token;
  }

  /// Revokes the token on the server so a copied token stops working.
  /// Revokes [token] on the server. The token is passed in because the
  /// session has already been forgotten on the device when this runs.
  Future<void> logout({required String token}) async {
    await _api.post('/auth/logout/', token: token);
  }
}
