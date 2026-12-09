import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:terrapeer_mobile/core/network/api_exception.dart';
import 'package:terrapeer_mobile/features/my_plants/domain/entities/plant.dart';

import '../helpers/test_app.dart';

void main() {
  Future<void> openMyPlants(WidgetTester tester) async {
    await tester.tap(find.text('My Plants'));
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  testWidgets('list shows plants, stats and attention badges', (tester) async {
    final repo = FakeMyPlantsRepository([
      samplePlant(id: 1, name: 'Tomat'),
      samplePlant(id: 2, name: 'Cabai', condition: PlantCondition.pests),
    ]);
    await pumpTerraPeer(tester, myPlants: repo);
    await openMyPlants(tester);

    expect(find.text('Tomat'), findsOneWidget);
    expect(find.text('Cabai'), findsOneWidget);
    expect(find.text('Ada hama'), findsOneWidget);
    expect(find.bySemanticsLabel('Total: 2'), findsOneWidget);
    expect(find.bySemanticsLabel('Perlu dicek: 1'), findsOneWidget);
  });

  testWidgets('empty garden invites adding the first plant', (tester) async {
    await pumpTerraPeer(tester, myPlants: FakeMyPlantsRepository([]));
    await openMyPlants(tester);

    expect(find.textContaining('Belum ada tanaman'), findsOneWidget);
  });

  testWidgets('load error offers a retry that works', (tester) async {
    final repo = FakeMyPlantsRepository()
      ..failReads = const ApiException(message: 'Server sedang sibuk.');
    await pumpTerraPeer(tester, myPlants: repo);
    await openMyPlants(tester);
    expect(find.text('Server sedang sibuk.'), findsOneWidget);

    repo.failReads = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Tomat balkon'), findsOneWidget);
  });

  testWidgets('search filters through the server', (tester) async {
    final repo = FakeMyPlantsRepository([
      samplePlant(id: 1, name: 'Tomat'),
      samplePlant(id: 2, name: 'Cabai'),
    ]);
    await pumpTerraPeer(tester, myPlants: repo);
    await openMyPlants(tester);

    await tester.enterText(
      find.widgetWithText(TextField, 'Cari nama atau spesies'),
      'cab',
    );
    await tester.pump(const Duration(milliseconds: 400)); // debounce
    await tester.pumpAndSettle();

    expect(find.text('Cabai'), findsOneWidget);
    expect(find.text('Tomat'), findsNothing);
    expect(repo.queries.last.search, 'cab');
  });

  testWidgets('"Perlu dicek" chip shows only plants needing attention', (
    tester,
  ) async {
    final repo = FakeMyPlantsRepository([
      samplePlant(id: 1, name: 'Tomat'),
      samplePlant(id: 2, name: 'Cabai', condition: PlantCondition.wilting),
    ]);
    await pumpTerraPeer(tester, myPlants: repo);
    await openMyPlants(tester);

    final attention = find.widgetWithText(FilterChip, 'Perlu dicek');
    await tester.ensureVisible(attention);
    await tester.pumpAndSettle();
    await tester.tap(attention);
    await tester.pumpAndSettle();

    expect(find.text('Tomat'), findsNothing);
    expect(find.text('Cabai'), findsOneWidget);
  });

  testWidgets('long-press selects plants and bulk delete removes them', (
    tester,
  ) async {
    final repo = FakeMyPlantsRepository([
      samplePlant(id: 1, name: 'Tomat'),
      samplePlant(id: 2, name: 'Cabai'),
      samplePlant(id: 3, name: 'Selada'),
    ]);
    await pumpTerraPeer(tester, myPlants: repo);
    await openMyPlants(tester);

    await tester.longPress(find.text('Tomat'));
    await tester.pump();
    await tester.tap(find.text('Selada'));
    await tester.pump();
    expect(find.text('2 dipilih'), findsOneWidget);

    await tester.tap(find.byTooltip('Hapus yang dipilih'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(repo.calls, ['bulk-delete:1,3']);
    expect(find.text('Tomat'), findsNothing);
    expect(find.text('Selada'), findsNothing);
    expect(find.text('Cabai'), findsOneWidget);
    expect(find.text('2 tanaman dihapus.'), findsOneWidget);
  });

  testWidgets('swipe to delete; a refused delete brings the plant back', (
    tester,
  ) async {
    final repo = FakeMyPlantsRepository([samplePlant(id: 1, name: 'Tomat')])
      ..failNextWrite = const ApiException(
        statusCode: 409,
        message: 'Tanaman ini masih dipakai di jurnal.',
      );
    await pumpTerraPeer(tester, myPlants: repo);
    await openMyPlants(tester);

    await tester.drag(find.text('Tomat'), const Offset(-500, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(find.text('Tanaman ini masih dipakai di jurnal.'), findsOneWidget);
    expect(find.text('Tomat'), findsOneWidget);
  });

  testWidgets('add a plant with a photo, then land on its page', (
    tester,
  ) async {
    final repo = FakeMyPlantsRepository([]);
    final picker = FakePhotoPicker();
    await pumpTerraPeer(tester, myPlants: repo, photoPicker: picker);
    await openMyPlants(tester);

    await tester.tap(
      find.widgetWithText(FloatingActionButton, 'Tambah tanaman'),
    );
    await tester.pumpAndSettle();

    // Empty form: validation runs before any request.
    await tester.tap(find.widgetWithText(FilledButton, 'Tambah tanaman'));
    await tester.pump();
    expect(find.text('Nama wajib diisi.'), findsOneWidget);
    expect(find.text('Spesies wajib diisi.'), findsOneWidget);
    expect(repo.calls, isEmpty);

    await tester.enterText(field('Spesies'), 'Basil');
    await tester.pump(
      const Duration(milliseconds: 500),
    ); // species suggestions debounce
    expect(repo.calls, ['species:Basil']);
    // Typing the name moves focus away, which closes the suggestions.
    await tester.enterText(field('Nama tanaman'), 'Basil dapur');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Tambah foto'));
    await tester.tap(find.text('Tambah foto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih dari galeri'));
    await tester.pumpAndSettle();
    expect(find.text('Ganti foto'), findsOneWidget);

    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Tambah tanaman'),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Tambah tanaman'));
    await tester.pumpAndSettle();

    expect(repo.calls.last, 'create');
    expect(repo.plants.single.name, 'Basil dapur');
    expect(repo.plants.single.photoCount, 1);
    expect(
      find.widgetWithText(AppBar, 'Basil dapur'),
      findsOneWidget,
    ); // detail page

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(
      find.text('Basil dapur'),
      findsOneWidget,
    ); // already in the list, no reload needed
  });

  testWidgets('detail: one-tap check-in, then it waits until tomorrow', (
    tester,
  ) async {
    final repo = FakeMyPlantsRepository();
    await pumpTerraPeer(tester, myPlants: repo);
    await openMyPlants(tester);
    await tester.tap(find.text('Tomat balkon'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.widgetWithText(ActionChip, 'Tanah kering'));
    await tester.tap(find.widgetWithText(ActionChip, 'Tanah kering'));
    await tester.pumpAndSettle();

    expect(repo.calls, ['check-in:dry_soil']);
    expect(find.text('Hari ini: Tanah kering'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'Tumbuh normal'), findsNothing);
  });

  testWidgets('detail: a refused check-in is undone with a message', (
    tester,
  ) async {
    final repo = FakeMyPlantsRepository()
      ..failNextWrite = const ApiException(
        statusCode: 409,
        message: 'Sudah check-in hari ini.',
      );
    await pumpTerraPeer(tester, myPlants: repo);
    await openMyPlants(tester);
    await tester.tap(find.text('Tomat balkon'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.widgetWithText(ActionChip, 'Layu'));
    await tester.tap(find.widgetWithText(ActionChip, 'Layu'));
    await tester.pumpAndSettle();

    expect(find.text('Sudah check-in hari ini.'), findsOneWidget);
    expect(find.text('Hari ini: Layu'), findsNothing);
    expect(find.widgetWithText(ActionChip, 'Layu'), findsOneWidget);
  });

  testWidgets('detail: changing the stage needs a photo', (tester) async {
    final repo = FakeMyPlantsRepository();
    await pumpTerraPeer(tester, myPlants: repo);
    await openMyPlants(tester);
    await tester.tap(find.text('Tomat balkon'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ganti tahap'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pindah ke Berbunga'));
    await tester.pump();
    expect(
      find.text('Tambahkan foto tanaman di tahap barunya.'),
      findsOneWidget,
    );
    expect(repo.calls, isEmpty);

    await tester.tap(find.text('Tambah foto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ambil foto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pindah ke Berbunga'));
    await tester.pumpAndSettle();

    expect(repo.calls, ['stage:flowering']);
    expect(repo.plants.single.stage, GrowthStage.flowering);
    await tester.scrollUntilVisible(
      find.text('Diari foto (1)'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Diari foto (1)'), findsOneWidget);
  });

  testWidgets('detail: edit saves and shows the new name', (tester) async {
    final repo = FakeMyPlantsRepository();
    await pumpTerraPeer(tester, myPlants: repo);
    await openMyPlants(tester);
    await tester.tap(find.text('Tomat balkon'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Edit tanaman'), findsOneWidget);
    await tester.enterText(field('Nama tanaman'), 'Tomat ceri');
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan perubahan'));
    await tester.pumpAndSettle();

    expect(repo.calls, ['update']);
    expect(find.widgetWithText(AppBar, 'Tomat ceri'), findsOneWidget);
  });

  testWidgets('detail: recap page shows the growing summary', (tester) async {
    await pumpTerraPeer(tester);
    await openMyPlants(tester);
    await tester.tap(find.text('Tomat balkon'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Rekap pertumbuhan'));
    await tester.pumpAndSettle();

    expect(find.text('Rekap pertumbuhan'), findsOneWidget);
    expect(find.text('75%'), findsOneWidget);
    expect(find.text('Lama tiap tahap'), findsOneWidget);
  });

  testWidgets('a bad plant id in the URL shows "not found"', (tester) async {
    await pumpTerraPeer(tester);
    final context = tester.element(find.byType(Scaffold).first);
    GoRouter.of(context).go('/my-plants/abc');
    await tester.pumpAndSettle();

    expect(find.text('Tanaman tidak ditemukan.'), findsOneWidget);
  });
}
