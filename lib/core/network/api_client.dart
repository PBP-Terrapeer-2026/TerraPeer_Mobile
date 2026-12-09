import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../config/env.dart';
import '../storage/token_storage.dart';
import 'api_exception.dart';

/// A file sent with [ApiClient.multipart], e.g. a photo picked from the gallery.
class UploadFile {
  /// Form field name expected by the serializer, e.g. `photo`.
  final String field;
  final String filename;
  final Uint8List bytes;

  const UploadFile({
    required this.field,
    required this.filename,
    required this.bytes,
  });
}

/// Single HTTP client for every module's Django REST Framework endpoint.
///
/// * Adds `Authorization: Token <token>` to authenticated requests.
/// * Encodes and decodes JSON (UTF-8).
/// * Turns every failure into an [ApiException].
/// * Calls [onUnauthorized] on HTTP 401 so the app can log the user out.
///
/// Usage inside a module's data source:
///   final json = await apiClient.get('/my-plants/');
class ApiClient {
  final http.Client _http;
  final TokenStorage _tokenStorage;
  final Duration timeout;

  /// Set by the auth layer; called when the server rejects the token.
  void Function()? onUnauthorized;

  ApiClient({
    required this._tokenStorage,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 20),
  }) : _http = httpClient ?? http.Client();

  Future<dynamic> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);

  /// [token] sends that token instead of the stored one, and a 401 then does
  /// not call [onUnauthorized] (used to revoke a session that already ended).
  Future<dynamic> post(
    String path, {
    Object? body,
    bool authenticated = true,
    String? token,
  }) => _send(
    'POST',
    path,
    body: body,
    authenticated: authenticated,
    token: token,
  );

  Future<dynamic> put(String path, {Object? body}) =>
      _send('PUT', path, body: body);

  Future<dynamic> patch(String path, {Object? body}) =>
      _send('PATCH', path, body: body);

  Future<dynamic> delete(String path) => _send('DELETE', path);

  /// `multipart/form-data` request, for endpoints that accept file uploads.
  Future<dynamic> multipart(
    String method,
    String path, {
    Map<String, String> fields = const {},
    List<UploadFile> files = const [],
  }) async {
    final request = http.MultipartRequest(method, Env.api(path))
      ..headers['Accept'] = 'application/json'
      ..fields.addAll(fields);
    for (final file in files) {
      request.files.add(
        http.MultipartFile.fromBytes(
          file.field,
          file.bytes,
          filename: file.filename,
        ),
      );
    }
    await _authorize(request, authenticated: true);
    return _decode(await _execute(request), authenticated: true);
  }

  /// Raw bytes of a protected file, e.g. a plant photo.
  ///
  /// [url] may be absolute (as returned by the API) or a path. Only its path
  /// is used and it is always requested from [Env.baseUrl], so the token is
  /// never sent to another host and an `http://` link from the server still
  /// goes over the configured (HTTPS) base URL.
  Future<Uint8List> getBytes(String url) async {
    final path = Uri.parse(url).path;
    final request = http.Request('GET', Uri.parse('${Env.baseUrl}$path'));
    await _authorize(request, authenticated: true);
    final response = await _execute(request);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.bodyBytes;
    }
    _fail(response, authenticated: true);
  }

  Future<dynamic> _send(
    String method,
    String path, {
    Object? body,
    Map<String, String>? query,
    bool authenticated = true,
    String? token,
  }) async {
    var uri = Env.api(path);
    if (query != null && query.isNotEmpty) {
      uri = uri.replace(queryParameters: {...uri.queryParameters, ...query});
    }

    final request = http.Request(method, uri)
      ..headers['Accept'] = 'application/json';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }
    await _authorize(request, authenticated: authenticated, token: token);
    return _decode(
      await _execute(request),
      authenticated: authenticated && token == null,
    );
  }

  Future<void> _authorize(
    http.BaseRequest request, {
    required bool authenticated,
    String? token,
  }) async {
    if (!authenticated) return;
    final value = token ?? await _tokenStorage.readToken();
    if (value != null) request.headers['Authorization'] = 'Token $value';
  }

  Future<http.Response> _execute(http.BaseRequest request) async {
    try {
      final streamed = await _http.send(request).timeout(timeout);
      return await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw const ApiException.network();
    } on http.ClientException {
      throw const ApiException.network();
    }
  }

  dynamic _decode(http.Response response, {required bool authenticated}) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final text = utf8.decode(response.bodyBytes);
      return text.isEmpty ? null : jsonDecode(text);
    }
    _fail(response, authenticated: authenticated);
  }

  Never _fail(http.Response response, {required bool authenticated}) {
    final error = ApiException.fromResponse(
      response.statusCode,
      utf8.decode(response.bodyBytes, allowMalformed: true),
    );
    if (authenticated && error.isUnauthorized) onUnauthorized?.call();
    throw error;
  }

  void close() => _http.close();
}
