import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:terrapeer_mobile/app.dart';
import 'package:terrapeer_mobile/core/network/api_client.dart';
import 'package:terrapeer_mobile/core/network/api_exception.dart';
import 'package:terrapeer_mobile/core/storage/token_storage.dart';
import 'package:terrapeer_mobile/features/auth/domain/entities/session.dart';
import 'package:terrapeer_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:terrapeer_mobile/features/auth/presentation/providers/auth_provider.dart';

import 'fake_my_plants_repository.dart';

export 'fake_my_plants_repository.dart';

const phoneSize = Size(400, 900);
const tabletSize = Size(1200, 900);

/// A 1x1 PNG, served for every image request in widget tests.
final onePixelPng = Uint8List.fromList(const [
  137,
  80,
  78,
  71,
  13,
  10,
  26,
  10,
  0,
  0,
  0,
  13,
  73,
  72,
  68,
  82,
  0,
  0,
  0,
  1,
  0,
  0,
  0,
  1,
  8,
  6,
  0,
  0,
  0,
  31,
  21,
  196,
  137,
  0,
  0,
  0,
  13,
  73,
  68,
  65,
  84,
  120,
  218,
  99,
  100,
  248,
  207,
  80,
  15,
  0,
  3,
  134,
  1,
  128,
  90,
  52,
  125,
  107,
  0,
  0,
  0,
  0,
  73,
  69,
  78,
  68,
  174,
  66,
  96,
  130,
]);

/// Answers every request locally, so widget tests never touch the network:
/// photos get a 1x1 PNG and every API call an empty JSON list.
http.Client fakeHttpClient() => MockClient(
  (request) async => request.url.path.endsWith('/image/')
      ? http.Response.bytes(onePixelPng, 200)
      : http.Response('[]', 200),
);

/// In-memory auth backend: accepts only farel / rahasia123.
class FakeAuthRepository implements AuthRepository {
  static const validUsername = 'farel';
  static const validPassword = 'rahasia123';

  Session? stored;
  int loginCalls = 0;
  int logoutCalls = 0;

  FakeAuthRepository({this.stored});

  @override
  Future<Session> login({
    required String username,
    required String password,
  }) async {
    loginCalls++;
    if (username != validUsername || password != validPassword) {
      throw const ApiException(
        statusCode: 400,
        message: 'Unable to log in with provided credentials.',
      );
    }
    return stored = Session(username: username, token: 'test-token');
  }

  @override
  Future<Session> register({
    required String username,
    required String password,
    required String passwordConfirmation,
  }) async {
    if (username == validUsername) {
      throw const ApiException(
        statusCode: 400,
        message: 'A user with that username already exists.',
        fieldErrors: {
          'username': ['A user with that username already exists.'],
        },
      );
    }
    return stored = Session(username: username, token: 'new-token');
  }

  @override
  Future<Session?> restoreSession() async => stored;

  @override
  Future<void> logout() async {
    logoutCalls++;
    stored = null;
  }
}

/// Pumps the full app (real router, shell and pages) with fake services.
Future<AuthProvider> pumpTerraPeer(
  WidgetTester tester, {
  bool loggedIn = true,
  Size size = phoneSize,
  FakeAuthRepository? repository,
  FakeMyPlantsRepository? myPlants,
  FakePhotoPicker? photoPicker,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final repo =
      repository ??
      FakeAuthRepository(
        stored: loggedIn
            ? const Session(
                username: FakeAuthRepository.validUsername,
                token: 'test-token',
              )
            : null,
      );
  final auth = AuthProvider(repo);
  await auth.restore();

  await tester.pumpWidget(
    TerraPeerApp(
      apiClient: ApiClient(
        tokenStorage: InMemoryTokenStorage(),
        httpClient: fakeHttpClient(),
      ),
      auth: auth,
      useGoogleFonts: false,
      myPlantsRepository: myPlants ?? FakeMyPlantsRepository(),
      photoPicker: photoPicker ?? FakePhotoPicker(),
    ),
  );
  await tester.pumpAndSettle();
  return auth;
}
