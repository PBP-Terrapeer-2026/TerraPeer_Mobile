import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:terrapeer_mobile/features/auth/domain/entities/session.dart';

import 'helpers/test_app.dart';

void main() {
  Finder field(String label) => find.widgetWithText(TextFormField, label);

  Future<void> openRegister(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.login));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Daftar'));
    await tester.pumpAndSettle();
    expect(find.text('Buat akun TerraPeer'), findsOneWidget);
  }

  testWidgets('register logs the new user in', (tester) async {
    final auth = await pumpTerraPeer(tester, loggedIn: false);
    await openRegister(tester);

    await tester.enterText(field('Username'), 'nadia');
    await tester.enterText(field('Password'), 'kebun-hijau-2026');
    await tester.enterText(field('Ulangi password'), 'kebun-hijau-2026');
    await tester.tap(find.widgetWithText(FilledButton, 'Daftar'));
    await tester.pumpAndSettle();

    expect(auth.isAuthenticated, isTrue);
    expect(auth.username, 'nadia');
    expect(find.text('Selamat datang di TerraPeer'), findsOneWidget);
  });

  testWidgets('register checks the form before calling the server', (
    tester,
  ) async {
    final auth = await pumpTerraPeer(tester, loggedIn: false);
    await openRegister(tester);

    await tester.enterText(field('Username'), 'nama dengan spasi');
    await tester.enterText(field('Password'), '12345678');
    await tester.enterText(field('Ulangi password'), '87654321');
    await tester.tap(find.widgetWithText(FilledButton, 'Daftar'));
    await tester.pump();

    expect(
      find.text('Hanya huruf, angka, dan @ . + - _ yang diperbolehkan.'),
      findsOneWidget,
    );
    expect(find.text('Password tidak boleh hanya angka.'), findsOneWidget);
    expect(find.text('Password tidak sama.'), findsOneWidget);
    expect(auth.isAuthenticated, isFalse);
  });

  testWidgets('a taken username shows the server message under the field', (
    tester,
  ) async {
    final auth = await pumpTerraPeer(tester, loggedIn: false);
    await openRegister(tester);

    await tester.enterText(field('Username'), FakeAuthRepository.validUsername);
    await tester.enterText(field('Password'), 'kebun-hijau-2026');
    await tester.enterText(field('Ulangi password'), 'kebun-hijau-2026');
    await tester.tap(find.widgetWithText(FilledButton, 'Daftar'));
    await tester.pumpAndSettle();

    expect(
      find.text('A user with that username already exists.'),
      findsOneWidget,
    );
    expect(auth.isAuthenticated, isFalse);
  });

  testWidgets('"Masuk" link goes back to the login page', (tester) async {
    await pumpTerraPeer(tester, loggedIn: false);
    await openRegister(tester);

    await tester.tap(find.widgetWithText(TextButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Selamat datang kembali'), findsOneWidget);
  });

  testWidgets('logout revokes the token through the repository', (
    tester,
  ) async {
    final repo = FakeAuthRepository(
      stored: const Session(
        username: FakeAuthRepository.validUsername,
        token: 'test-token',
      ),
    );
    final auth = await pumpTerraPeer(tester, repository: repo);

    await auth.logout();
    await tester.pumpAndSettle();

    expect(repo.logoutCalls, 1);
    expect(repo.stored, isNull);
  });
}
