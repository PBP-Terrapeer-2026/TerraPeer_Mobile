import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terrapeer_mobile/features/plant_care/domain/entities/care_plant.dart';
import 'package:terrapeer_mobile/features/plant_care/domain/entities/care_task.dart';

import 'fake_care_task_repository.dart';

void main() {
  late DateTime today;
  late CarePlant tomato;

  setUp(() {
    final now = DateTime.now();
    today = DateTime(now.year, now.month, now.day);
    tomato = const CarePlant(
      id: 1,
      name: 'Cherry Tomato',
      speciesName: 'Solanum lycopersicum',
      status: 'active',
    );
  });

  group('CareTaskFormPage & CareTaskDetailSheet flows', () {
    testWidgets(
      'pill FAB Tambah tugas opens Buat tugas baru form, picks action & repeat pill, validates, and submits',
      (tester) async {
        final repo = FakeCareTaskRepository(plants: [tomato]);
        await pumpPlantCarePage(tester, repo);

        await tester.tap(
          find.widgetWithText(FloatingActionButton, 'Tambah tugas'),
        );
        await tester.pumpAndSettle();
        expect(find.text('Buat tugas baru'), findsOneWidget);

        // Selecting Pemangkasan updates default title automatically
        await tester.tap(find.text('Pemangkasan'));
        await tester.pumpAndSettle();
        expect(find.text('Pangkas daun kuning'), findsOneWidget);

        // Select Mingguan repeat pill
        await scrollCareTo(tester, find.text('Mingguan'));
        await tester.tap(find.text('Mingguan'));
        await tester.pumpAndSettle();

        // Blank title validation
        await tester.enterText(
          find.widgetWithText(
            TextFormField,
            'Contoh: Siram pagi di pangkal batang',
          ),
          '   ',
        );
        await scrollCareTo(tester, find.text('Simpan tugas'));
        await tester.tap(find.text('Simpan tugas'));
        await tester.pump();
        expect(find.text('Judul tugas wajib diisi.'), findsOneWidget);

        // Valid submit
        await tester.enterText(
          find.widgetWithText(
            TextFormField,
            'Contoh: Siram pagi di pangkal batang',
          ),
          'Pangkas mingguan',
        );
        await scrollCareTo(tester, find.text('Simpan tugas'));
        await tester.tap(find.text('Simpan tugas'));
        await tester.pumpAndSettle();

        expect(find.text('Pangkas mingguan'), findsOneWidget);
        expect(
          find.text('Tugas perawatan berhasil ditambahkan.'),
          findsOneWidget,
        );
        expect(repo.tasks.single.actionType, 'Pruning');
        expect(repo.tasks.single.repeatEvery, 7);
      },
    );

    testWidgets(
      'detail sheet edits pending task and deletes with confirmation',
      (tester) async {
        final repo = FakeCareTaskRepository(
          plants: [tomato],
          tasks: [
            CareTask(
              id: 1,
              plantId: 1,
              plantName: 'Cherry Tomato',
              plantSpecies: 'Solanum lycopersicum',
              plantStatus: 'active',
              title: 'Cek daun',
              actionType: 'Inspection',
              dueDate: today,
              repeatEvery: null,
              repeatLabel: 'Does not repeat',
              instructions: 'Lihat bagian bawah daun.',
              status: 'Pending',
              completedAt: null,
              overdue: false,
            ),
          ],
        );

        await pumpPlantCarePage(tester, repo);

        await tester.tap(find.byTooltip('Detail tugas'));
        await tester.pumpAndSettle();
        expect(find.text('Lihat bagian bawah daun.'), findsOneWidget);

        await tester.tap(find.widgetWithText(OutlinedButton, 'Edit'));
        await tester.pumpAndSettle();
        expect(find.text('Edit tugas perawatan'), findsOneWidget);

        await tester.enterText(
          find.widgetWithText(
            TextFormField,
            'Contoh: Siram pagi di pangkal batang',
          ),
          'Cek hama daun',
        );
        await scrollCareTo(tester, find.text('Simpan perubahan'));
        await tester.tap(find.text('Simpan perubahan'));
        await tester.pumpAndSettle();
        expect(find.text('Cek hama daun'), findsOneWidget);
        expect(
          find.text('Perubahan tugas perawatan disimpan.'),
          findsOneWidget,
        );

        await tester.tap(find.text('Cek hama daun'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(TextButton, 'Hapus'));
        await tester.pumpAndSettle();
        expect(find.text('Hapus tugas perawatan?'), findsOneWidget);

        await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
        await tester.pumpAndSettle();

        expect(find.text('Cek hama daun'), findsNothing);
        expect(find.text('Tugas perawatan dihapus.'), findsOneWidget);
      },
    );
  });
}
