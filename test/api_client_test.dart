import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:terrapeer_mobile/core/config/env.dart';
import 'package:terrapeer_mobile/core/network/api_client.dart';
import 'package:terrapeer_mobile/core/network/api_exception.dart';
import 'package:terrapeer_mobile/core/storage/token_storage.dart';

void main() {
  late List<http.BaseRequest> sent;
  late InMemoryTokenStorage storage;

  ApiClient client(Future<http.Response> Function(http.Request) handler) {
    return ApiClient(
      tokenStorage: storage,
      httpClient: MockClient((request) {
        sent.add(request);
        return handler(request);
      }),
    );
  }

  setUp(() async {
    sent = [];
    storage = InMemoryTokenStorage();
    await storage.save(token: 'abc123', username: 'farel');
  });

  test('multipart sends fields, the file and the token', () async {
    final api = client((request) async {
      final body = utf8.decode(request.bodyBytes, allowMalformed: true);
      expect(
        request.headers['content-type'],
        startsWith('multipart/form-data'),
      );
      expect(body, contains('name="caption"'));
      expect(body, contains('Daun baru'));
      expect(body, contains('filename="daun.jpg"'));
      return http.Response('{"id": 5}', 201);
    });

    final json = await api.multipart(
      'POST',
      '/my-plants/1/photos/',
      fields: {'caption': 'Daun baru'},
      files: [
        UploadFile(
          field: 'photo',
          filename: 'daun.jpg',
          bytes: Uint8List.fromList([1, 2, 3]),
        ),
      ],
    );

    expect(json, {'id': 5});
    expect(sent.single.url, Env.api('/my-plants/1/photos/'));
    expect(sent.single.headers['Authorization'], 'Token abc123');
  });

  test('multipart errors keep the field messages', () async {
    final api = client(
      (_) async => http.Response('{"photo": ["Upload a valid image."]}', 400),
    );

    await expectLater(
      api.multipart('POST', '/my-plants/1/photos/'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.errorFor('photo'),
          'photo error',
          'Upload a valid image.',
        ),
      ),
    );
  });

  test('getBytes only ever calls the configured server', () async {
    final api = client((_) async => http.Response.bytes([9, 8, 7], 200));

    final bytes = await api.getBytes(
      'http://evil.example/api/v1/my-plants/1/photos/2/image/',
    );

    expect(bytes, [9, 8, 7]);
    final url = sent.single.url;
    expect('${url.scheme}://${url.authority}', Env.baseUrl);
    expect(url.path, '/api/v1/my-plants/1/photos/2/image/');
    expect(sent.single.headers['Authorization'], 'Token abc123');
  });

  test('a 401 on any request reports the expired login', () async {
    var expired = 0;
    final api = client(
      (_) async => http.Response('{"detail": "Invalid token."}', 401),
    )..onUnauthorized = () => expired++;

    await expectLater(
      api.getBytes('/api/v1/my-plants/1/photos/2/image/'),
      throwsA(isA<ApiException>()),
    );
    await expectLater(
      api.multipart('POST', '/my-plants/'),
      throwsA(isA<ApiException>()),
    );
    expect(expired, 2);
  });

  test('empty 204 bodies decode to null', () async {
    final api = client((_) async => http.Response('', 204));
    expect(await api.delete('/my-plants/1/'), isNull);
  });
}
