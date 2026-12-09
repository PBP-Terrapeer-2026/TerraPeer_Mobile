import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terrapeer_mobile/features/plant_care/domain/entities/care_plant.dart';
import 'package:terrapeer_mobile/features/plant_care/domain/entities/care_task.dart';
import 'package:terrapeer_mobile/features/plant_care/domain/entities/care_weather.dart';

import 'fake_care_task_repository.dart';

void main() {
  late DateTime today;
  late CarePlant tomato;
  late CareSpace balcony;

  setUp(() {
    final now = DateTime.now();
    today = DateTime(now.year, now.month, now.day);
    tomato = const CarePlant(
      id: 1,
      name: 'Cherry Tomato',
      speciesName: 'Solanum lycopersicum',
      status: 'active',
    );
    balcony = const CareSpace(
      id: 10,
      name: 'Balkon',
      city: 'Depok',
      region: 'West Java',
      country: 'Indonesia',
      timezone: 'Asia/Jakarta',
    );
  });

  group('PlantCarePage main schedule & integrations', () {
    testWidgets(
      'renders Jadwal hari ini header, TERLAMBAT badge, Tips card, and recovers from error',
      (tester) async {
        final repo = FakeCareTaskRepository(
          plants: [tomato],
          spaces: [balcony],
          tasks: [
            CareTask(
              id: 1,
              plantId: 1,
              plantName: 'Cherry Tomato',
              plantSpecies: 'Solanum lycopersicum',
              plantStatus: 'active',
              title: 'Siram Basil Dapur',
              actionType: 'Watering',
              dueDate: today.subtract(const Duration(days: 1)),
              repeatEvery: 2,
              repeatLabel: 'Every 2 days',
              instructions: 'Cek tanah dulu.',
              status: 'Pending',
              completedAt: null,
              overdue: true,
            ),
          ],
        )..failList = true;

        await pumpPlantCarePage(tester, repo);

        expect(find.text('Server error.'), findsOneWidget);
        expect(find.text('Coba lagi'), findsOneWidget);

        repo.failList = false;
        await tester.tap(find.text('Coba lagi'));
        await tester.pumpAndSettle();

        expect(find.text('Jadwal hari ini'), findsOneWidget);
        expect(find.text('Belum · 1'), findsOneWidget);
        expect(find.text('Selesai · 0'), findsOneWidget);
        expect(find.text('Semua · 1'), findsOneWidget);
        expect(find.text('TERLAMBAT'), findsOneWidget);
        expect(find.text('Terlambat'), findsOneWidget);
        expect(find.text('Siram Basil Dapur'), findsOneWidget);
        expect(find.text('Tips'), findsOneWidget);
      },
    );

    testWidgets(
      'Belum / Selesai / Semua switch, Waktu filter, live search, and Reset filter work',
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
              title: 'Siram pagi',
              actionType: 'Watering',
              dueDate: today,
              repeatEvery: null,
              repeatLabel: 'Does not repeat',
              instructions: '',
              status: 'Pending',
              completedAt: null,
              overdue: false,
            ),
            CareTask(
              id: 2,
              plantId: 1,
              plantName: 'Cherry Tomato',
              plantSpecies: 'Solanum lycopersicum',
              plantStatus: 'active',
              title: 'Pupuk besok',
              actionType: 'Fertilizing',
              dueDate: today.add(const Duration(days: 1)),
              repeatEvery: null,
              repeatLabel: 'Does not repeat',
              instructions: '',
              status: 'Pending',
              completedAt: null,
              overdue: false,
            ),
            CareTask(
              id: 3,
              plantId: 1,
              plantName: 'Cherry Tomato',
              plantSpecies: 'Solanum lycopersicum',
              plantStatus: 'active',
              title: 'Pangkas daun kuning',
              actionType: 'Pruning',
              dueDate: today,
              repeatEvery: null,
              repeatLabel: 'Does not repeat',
              instructions: '',
              status: 'Completed',
              completedAt: today,
              overdue: false,
            ),
          ],
        );

        await pumpPlantCarePage(tester, repo);

        expect(find.text('HARI INI'), findsOneWidget);
        expect(find.text('MENDATANG'), findsOneWidget);
        expect(find.text('Siram pagi'), findsOneWidget);
        expect(find.text('Pupuk besok'), findsOneWidget);
        expect(find.text('Pangkas daun kuning'), findsNothing);

        // Switch to Selesai tab
        await tester.tap(find.text('Selesai · 1'));
        await tester.pumpAndSettle();
        expect(find.text('SELESAI'), findsOneWidget);
        expect(find.text('Pangkas daun kuning'), findsOneWidget);
        expect(find.text('Siram pagi'), findsNothing);

        // Switch to Semua tab -> shows pending and completed
        await tester.tap(find.text('Semua · 3'));
        await tester.pumpAndSettle();
        expect(find.text('Siram pagi'), findsOneWidget);
        expect(find.text('Pangkas daun kuning'), findsOneWidget);

        // Switch back to Belum and open filter panel
        await tester.tap(find.text('Belum · 2'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Cari & filter'));
        await tester.pumpAndSettle();

        // Use Waktu dropdown -> Mendatang
        await tester.tap(find.text('Semua tanggal'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Mendatang').last);
        await tester.pumpAndSettle();
        expect(find.text('Pupuk besok'), findsOneWidget);
        expect(find.text('Siram pagi'), findsNothing);

        await tester.tap(find.text('Reset filter'));
        await tester.pumpAndSettle();
        expect(find.text('Siram pagi'), findsOneWidget);

        // Search & clear
        await tester.enterText(find.byType(TextField), 'siram');
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();
        expect(find.text('Siram pagi'), findsOneWidget);
        expect(find.text('Pupuk besok'), findsNothing);

        await tester.tap(find.byTooltip('Hapus pencarian'));
        await tester.pumpAndSettle();
        expect(find.text('Pupuk besok'), findsOneWidget);
      },
    );

    testWidgets('complete and undo buttons update task and handle 409', (
      tester,
    ) async {
      final repo = FakeCareTaskRepository(
        plants: [tomato],
        tasks: [
          CareTask(
            id: 1,
            plantId: 1,
            plantName: 'Cherry Tomato',
            plantSpecies: 'Solanum lycopersicum',
            plantStatus: 'active',
            title: 'Siram rutin',
            actionType: 'Watering',
            dueDate: today,
            repeatEvery: 3,
            repeatLabel: 'Every 3 days',
            instructions: '',
            status: 'Pending',
            completedAt: null,
            overdue: false,
          ),
        ],
      );

      await pumpPlantCarePage(tester, repo);

      await tester.tap(find.byTooltip('Tandai selesai'));
      await tester.pumpAndSettle();
      expect(find.text('Belum · 1'), findsOneWidget);
      expect(find.text('Selesai · 1'), findsOneWidget);
      expect(
        find.text('Tugas selesai. Jadwal berikutnya sudah dibuat.'),
        findsOneWidget,
      );

      await scrollCareTo(tester, find.text('Selesai · 1'), delta: -200);
      await tester.tap(find.text('Selesai · 1'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Batalkan selesai'));
      await tester.pumpAndSettle();
      expect(
        find.text('Tugas dikembalikan ke daftar menunggu.'),
        findsOneWidget,
      );

      await scrollCareTo(tester, find.text('Belum · 1'), delta: -200);
      await tester.tap(find.text('Belum · 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Tandai selesai'));
      await tester.pumpAndSettle();

      await scrollCareTo(tester, find.text('Selesai · 1'), delta: -200);
      await tester.tap(find.text('Selesai · 1'));
      await tester.pumpAndSettle();

      repo.failUndoWithConflict = true;
      await tester.tap(find.byTooltip('Batalkan selesai'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Cannot undo: the next reminder has been changed or completed.',
        ),
        findsOneWidget,
      );
    });

    testWidgets(
      'weather banner shows rain hint on watering cards, assigns space, and supports snooze Urungkan',
      (tester) async {
        final repo = FakeCareTaskRepository(
          plants: [tomato],
          spaces: [balcony],
          tasks: [
            CareTask(
              id: 1,
              plantId: 1,
              plantName: 'Cherry Tomato',
              plantSpecies: 'Solanum lycopersicum',
              plantStatus: 'active',
              title: 'Siram tomat pot',
              actionType: 'Watering',
              dueDate: today,
              repeatEvery: null,
              repeatLabel: 'Does not repeat',
              instructions: '',
              status: 'Pending',
              completedAt: null,
              overdue: false,
            ),
          ],
          weatherResponse: CareWeather(
            plantId: 1,
            plantName: 'Cherry Tomato',
            space: balcony,
            state: 'ready',
            demo: false,
            days: [
              CareWeatherDay(
                date: today,
                low: 23,
                high: 27,
                rain: 80,
                mm: 7.5,
                label: 'Rainy',
                style: 'rainy',
                icon: 'rain',
              ),
            ],
          ),
        );

        await pumpPlantCarePage(tester, repo);

        expect(find.text('Prakiraan Cuaca · Cherry Tomato'), findsOneWidget);
        expect(
          find.text('Peluang hujan 80% · Penyiraman luar mungkin belum perlu.'),
          findsOneWidget,
        );
        expect(
          find.text('Saran cuaca · 1 tugas disarankan ditunda'),
          findsOneWidget,
        );
        expect(find.text('Hujan 80% · Tunda siram?'), findsOneWidget);
        expect(find.text('Tunda besok'), findsOneWidget);

        // 1-tap Tunda besok on rainy card moves HARI INI -> MENDATANG, and Urungkan restores HARI INI
        await tester.tap(find.text('Tunda besok'));
        await tester.pumpAndSettle();
        expect(find.text('MENDATANG'), findsOneWidget);
        expect(find.text('HARI INI'), findsNothing);

        await tester.tap(find.widgetWithText(SnackBarAction, 'Urungkan'));
        await tester.pumpAndSettle();
        expect(find.text('HARI INI'), findsOneWidget);
        expect(find.text('MENDATANG'), findsNothing);

        // Tap banner -> 4-day forecast sheet -> Ubah lokasi
        await tester.tap(find.text('Prakiraan Cuaca · Cherry Tomato'));
        await tester.pumpAndSettle();
        expect(find.text('23° – 27°C'), findsOneWidget);
        await tester.tap(find.text('Ubah lokasi'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Balkon'));
        await tester.pumpAndSettle();
        expect(repo.lastAssignedSpaceId, 10);
      },
    );

    testWidgets(
      'refresh failure surfaces inline alert while keeping tasks visible, unmatched date drops forecast, and long space picker scrolls',
      (tester) async {
        final manySpaces = [
          balcony,
          for (var i = 1; i <= 15; i++)
            CareSpace(
              id: 100 + i,
              name: 'Ruang Tanam $i',
              city: 'Depok',
              region: 'West Java',
              country: 'Indonesia',
              timezone: 'Asia/Jakarta',
            ),
        ];
        final nextWeekDay = DateTime(today.year, today.month, today.day + 7);
        final repo = FakeCareTaskRepository(
          plants: [tomato],
          spaces: manySpaces,
          tasks: [
            CareTask(
              id: 1,
              plantId: 1,
              plantName: 'Cherry Tomato',
              plantSpecies: 'Solanum lycopersicum',
              plantStatus: 'active',
              title: 'Siram tomat pot',
              actionType: 'Watering',
              dueDate: today,
              repeatEvery: null,
              repeatLabel: 'Does not repeat',
              instructions: '',
              status: 'Pending',
              completedAt: null,
              overdue: false,
            ),
            CareTask(
              id: 2,
              plantId: 1,
              plantName: 'Cherry Tomato',
              plantSpecies: 'Solanum lycopersicum',
              plantStatus: 'active',
              title: 'Pangkas minggu depan',
              actionType: 'Pruning',
              dueDate: nextWeekDay,
              repeatEvery: null,
              repeatLabel: 'Does not repeat',
              instructions: '',
              status: 'Pending',
              completedAt: null,
              overdue: false,
            ),
          ],
          weatherResponse: CareWeather(
            plantId: 1,
            plantName: 'Cherry Tomato',
            space: balcony,
            state: 'ready',
            demo: false,
            days: [
              CareWeatherDay(
                date: today,
                low: 23,
                high: 27,
                rain: 80,
                mm: 7.5,
                label: 'Rainy',
                style: 'rainy',
                icon: 'rain',
              ),
            ],
          ),
        );

        await pumpPlantCarePage(tester, repo);

        // Selecting a week outside forecast range clears today's rain summary instead of substituting today's forecast.
        await tester.tap(find.byTooltip('Pekan berikutnya'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('${nextWeekDay.day}').first);
        await tester.pumpAndSettle();
        expect(
          find.text('Peluang hujan 80% · Penyiraman luar mungkin belum perlu.'),
          findsNothing,
        );

        // Long growing-space picker scrolls smoothly without RenderFlex overflow.
        await tester.tap(find.text('Prakiraan Cuaca · Cherry Tomato'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ubah lokasi'));
        await tester.pumpAndSettle();
        expect(find.text('Lokasi Cuaca untuk Cherry Tomato'), findsOneWidget);
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        // Failing pull-to-refresh preserves visible tasks AND shows inline error banner.
        await tester.tap(find.byTooltip('Pekan sebelumnya'));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(ActionChip));
        await tester.pumpAndSettle();

        repo.failList = true;
        await tester.fling(
          find.byType(ListView).first,
          const Offset(0, 300),
          1000,
        );
        await tester.pumpAndSettle();

        expect(find.text('Siram tomat pot'), findsOneWidget);
        expect(find.text('Server error.'), findsOneWidget);
        expect(find.text('Muat ulang'), findsOneWidget);
      },
    );
  });
}
