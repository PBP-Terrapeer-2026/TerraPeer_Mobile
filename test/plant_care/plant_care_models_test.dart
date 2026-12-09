import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:terrapeer_mobile/features/plant_care/data/models/care_task_model.dart';
import 'package:terrapeer_mobile/features/plant_care/data/models/care_weather_model.dart';
import 'package:terrapeer_mobile/features/plant_care/domain/entities/care_plant.dart';
import 'package:terrapeer_mobile/features/plant_care/domain/entities/care_task.dart';
import 'package:terrapeer_mobile/features/plant_care/domain/entities/care_weather.dart';
import 'package:terrapeer_mobile/features/plant_care/presentation/providers/plant_care_provider.dart';

import 'fake_care_task_repository.dart';

void main() {
  group('Plant Care models', () {
    test('CareTaskModel parses enhanced JSON and legacy fallback JSON', () {
      final enhanced = CareTaskModel.fromJson({
        'id': 7,
        'plant': 2,
        'plant_name': 'Mint',
        'plant_species': 'Mentha',
        'plant_status': 'active',
        'title': 'Water mint',
        'action_type': 'Watering',
        'due_date': '2026-12-08',
        'repeat_every': 3,
        'repeat_label': 'Every 3 days',
        'instructions': 'Morning only',
        'status': 'Pending',
        'overdue': false,
        'completed_at': null,
      });
      expect(enhanced.plantName, 'Mint');
      expect(enhanced.repeatLabel, 'Every 3 days');
      expect(enhanced.overdue, isFalse);

      final legacy = CareTaskModel.fromJson({
        'id': 8,
        'plant': 3,
        'title': 'Old task',
        'action_type': 'Pruning',
        'due_date': '2020-01-01',
        'repeat_every': 1,
        'instructions': '',
        'status': 'Pending',
        'completed_at': null,
      });
      expect(legacy.plantName, '');
      expect(legacy.repeatLabel, 'Every day');
      expect(legacy.overdue, isTrue);
    });

    test('CareWeatherModel parses weather response', () {
      final weather = CareWeatherModel.fromJson({
        'plant_id': 1,
        'plant_name': 'Tomato',
        'state': 'ready',
        'demo': false,
        'space': {
          'id': 10,
          'name': 'Balcony',
          'city': 'Depok',
          'region': 'West Java',
          'country': 'Indonesia',
          'timezone': 'Asia/Jakarta',
        },
        'days': [
          {
            'date': '2026-12-07',
            'low': 24,
            'high': 32,
            'rain': 60,
            'mm': 2.0,
            'label': 'Partly cloudy',
            'style': 'mixed',
            'icon': 'cloudsun',
          },
        ],
      });
      expect(weather.hasLocation, isTrue);
      expect(weather.space?.name, 'Balcony');
      expect(weather.days.single.high, 32);
    });
  });

  group('PlantCareProvider filters & rain detection', () {
    test(
      'supports When filter, All status filter, rain hint, and date restore',
      () async {
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final tomorrow = today.add(const Duration(days: 1));
        const tomato = CarePlant(
          id: 1,
          name: 'Cherry Tomato',
          speciesName: 'Solanum lycopersicum',
          status: 'active',
        );
        const balcony = CareSpace(
          id: 10,
          name: 'Balcony',
          city: 'Depok',
          region: 'West Java',
          country: 'Indonesia',
          timezone: 'Asia/Jakarta',
        );
        final waterToday = CareTask(
          id: 1,
          plantId: 1,
          plantName: 'Cherry Tomato',
          plantSpecies: 'Solanum lycopersicum',
          plantStatus: 'active',
          title: 'Water tomato',
          actionType: 'Watering',
          dueDate: today,
          repeatEvery: 1,
          repeatLabel: 'Every day',
          instructions: '',
          status: 'Pending',
          completedAt: null,
          overdue: false,
        );
        final pruneTomorrow = CareTask(
          id: 2,
          plantId: 1,
          plantName: 'Cherry Tomato',
          plantSpecies: 'Solanum lycopersicum',
          plantStatus: 'active',
          title: 'Prune leaves',
          actionType: 'Pruning',
          dueDate: tomorrow,
          repeatEvery: null,
          repeatLabel: 'Does not repeat',
          instructions: '',
          status: 'Pending',
          completedAt: null,
          overdue: false,
        );
        final doneYesterday = CareTask(
          id: 3,
          plantId: 1,
          plantName: 'Cherry Tomato',
          plantSpecies: 'Solanum lycopersicum',
          plantStatus: 'active',
          title: 'Inspect leaves',
          actionType: 'Inspection',
          dueDate: today.subtract(const Duration(days: 1)),
          repeatEvery: null,
          repeatLabel: 'Does not repeat',
          instructions: '',
          status: 'Completed',
          completedAt: today,
          overdue: false,
        );

        final repo = FakeCareTaskRepository(
          plants: [tomato],
          spaces: [balcony],
          tasks: [waterToday, pruneTomorrow, doneYesterday],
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
                rain: 85,
                mm: 9.0,
                label: 'Rainy',
                style: 'rainy',
                icon: 'rain',
              ),
            ],
          ),
        );

        final provider = PlantCareProvider(repo);
        await provider.loadAll();

        expect(provider.visibleTodoCount, 2);
        expect(provider.visibleDoneCount, 1);
        expect(provider.visibleAllCount, 3);
        expect(provider.isRainExpectedForTask(waterToday), isTrue);
        expect(provider.weatherAffectedTaskCount, 1);
        expect(
          provider.weatherAdviceForTask(waterToday)?.suggestSnooze,
          isTrue,
        );
        expect(provider.isRainExpectedForTask(pruneTomorrow), isFalse);

        // Verify heat advice when high >= 32 without rain
        repo.weatherResponse = CareWeather(
          plantId: 1,
          plantName: 'Cherry Tomato',
          space: balcony,
          state: 'ready',
          demo: false,
          days: [
            CareWeatherDay(
              date: today,
              low: 25,
              high: 33,
              rain: 10,
              mm: 0.0,
              label: 'Sunny',
              style: 'sunny',
              icon: 'sun',
            ),
          ],
        );
        await provider.loadWeather();
        final heatAdvice = provider.weatherAdviceForTask(waterToday);
        expect(heatAdvice?.tone, CareWeatherAdviceTone.heat);
        expect(heatAdvice?.suggestSnooze, isFalse);

        provider.setStatusFilter(CareStatusFilter.all);
        expect(provider.filteredTasks.length, 3);

        provider.setTimeFilter(CareTimeFilter.today);
        expect(provider.filteredTasks.map((t) => t.id), [1]);

        provider.setTimeFilter(CareTimeFilter.upcoming);
        expect(provider.filteredTasks.map((t) => t.id), [2]);

        await provider.resetFilters();
        final snoozed = await provider.snoozeTaskToTomorrow(waterToday);
        expect(snoozed.dueDate, tomorrow);

        final restored = await provider.restoreTaskDueDate(snoozed, today);
        expect(restored.dueDate, today);
      },
    );

    test('CareTask.isOverdue updates on local-day rollover even when cached overdue is false', () {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final yesterday = DateTime(today.year, today.month, today.day - 1);

      final rolledOverPending = CareTask(
        id: 1,
        plantId: 1,
        plantName: 'Basil',
        plantSpecies: 'Ocimum',
        plantStatus: 'active',
        title: 'Siram pagi',
        actionType: CareActionTypes.watering,
        dueDate: yesterday,
        repeatEvery: null,
        repeatLabel: 'Does not repeat',
        instructions: '',
        status: 'Pending',
        completedAt: null,
        overdue: false,
      );
      final completedYesterday = CareTask(
        id: 2,
        plantId: 1,
        plantName: 'Basil',
        plantSpecies: 'Ocimum',
        plantStatus: 'active',
        title: 'Pupuk kemarin',
        actionType: CareActionTypes.fertilizing,
        dueDate: yesterday,
        repeatEvery: null,
        repeatLabel: 'Does not repeat',
        instructions: '',
        status: 'Completed',
        completedAt: today,
        overdue: false,
      );

      expect(rolledOverPending.isOverdue, isTrue);
      expect(completedYesterday.isOverdue, isFalse);
    });

    test('filter cache recomputes when local day advances and weatherSnoozeTaskCount excludes heat-only advice', () async {
      final now = DateTime.now();
      final day1 = DateTime(now.year, now.month, now.day);
      final day2 = DateTime(day1.year, day1.month, day1.day + 1);
      DateTime clock = day1;

      const tomato = CarePlant(
        id: 1,
        name: 'Cherry Tomato',
        speciesName: 'Solanum',
        status: 'active',
      );
      const balcony = CareSpace(
        id: 10,
        name: 'Balkon',
        city: 'Depok',
        region: 'West Java',
        country: 'Indonesia',
        timezone: 'Asia/Jakarta',
      );
      final waterDay1 = CareTask(
        id: 1,
        plantId: 1,
        plantName: 'Cherry Tomato',
        plantSpecies: 'Solanum',
        plantStatus: 'active',
        title: 'Siram',
        actionType: CareActionTypes.watering,
        dueDate: day1,
        repeatEvery: null,
        repeatLabel: 'Does not repeat',
        instructions: '',
        status: 'Pending',
        completedAt: null,
        overdue: false,
      );
      final repotDay2 = CareTask(
        id: 2,
        plantId: 1,
        plantName: 'Cherry Tomato',
        plantSpecies: 'Solanum',
        plantStatus: 'active',
        title: 'Ganti pot',
        actionType: CareActionTypes.repotting,
        dueDate: day2,
        repeatEvery: null,
        repeatLabel: 'Does not repeat',
        instructions: '',
        status: 'Pending',
        completedAt: null,
        overdue: false,
      );

      final repo = FakeCareTaskRepository(
        plants: [tomato],
        spaces: [balcony],
        tasks: [waterDay1, repotDay2],
        weatherResponse: CareWeather(
          plantId: 1,
          plantName: 'Cherry Tomato',
          space: balcony,
          state: 'ready',
          demo: false,
          days: [
            CareWeatherDay(
              date: day2,
              low: 25,
              high: 35,
              rain: 80,
              mm: 12.0,
              label: 'Stormy & hot',
              style: 'rainy',
              icon: 'rain',
            ),
          ],
        ),
      );

      final provider = PlantCareProvider(repo, now: () => clock);
      await provider.loadAll();

      expect(provider.weatherAffectedTaskCount, 1);
      expect(provider.weatherSnoozeTaskCount, 0);
      expect(provider.weatherHeatTaskCount, 1);

      provider.setTimeFilter(CareTimeFilter.today);
      expect(provider.filteredTasks.map((t) => t.id), [1]);

      // Advance clock across midnight -> cached Today filter must recompute to day2.
      clock = day2;
      provider.setStatusFilter(CareStatusFilter.all);
      expect(provider.filteredTasks.map((t) => t.id), [2]);
    });

    test('loadWeather ignores stale out-of-order response and concurrent completions preserve newer state', () async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      const plantA = CarePlant(
        id: 1,
        name: 'Basil',
        speciesName: 'Ocimum',
        status: 'active',
      );
      const plantB = CarePlant(
        id: 2,
        name: 'Mint',
        speciesName: 'Mentha',
        status: 'active',
      );
      final taskA = CareTask(
        id: 1,
        plantId: 1,
        plantName: 'Basil',
        plantSpecies: 'Ocimum',
        plantStatus: 'active',
        title: 'Siram Basil',
        actionType: CareActionTypes.watering,
        dueDate: today,
        repeatEvery: null,
        repeatLabel: 'Does not repeat',
        instructions: '',
        status: 'Pending',
        completedAt: null,
        overdue: false,
      );
      final taskB = CareTask(
        id: 2,
        plantId: 2,
        plantName: 'Mint',
        plantSpecies: 'Mentha',
        plantStatus: 'active',
        title: 'Pangkas Mint',
        actionType: CareActionTypes.pruning,
        dueDate: today,
        repeatEvery: null,
        repeatLabel: 'Does not repeat',
        instructions: '',
        status: 'Pending',
        completedAt: null,
        overdue: false,
      );

      final repo = _RaceFakeRepository(
        plants: [plantA, plantB],
        tasks: [taskA, taskB],
      );
      final provider = PlantCareProvider(repo);
      await provider.loadAll();

      // Out-of-order weather responses: plant 1 completes AFTER plant 2.
      final weather1 = Completer<CareWeather>();
      final weather2 = Completer<CareWeather>();
      repo.weatherCompleters[1] = weather1;
      repo.weatherCompleters[2] = weather2;

      final f1 = provider.setSelectedPlant(1);
      final f2 = provider.setSelectedPlant(2);
      weather2.complete(
        const CareWeather(
          plantId: 2,
          plantName: 'Mint',
          space: null,
          state: 'ready',
          demo: false,
          days: [],
        ),
      );
      await f2;
      weather1.complete(
        const CareWeather(
          plantId: 1,
          plantName: 'Basil',
          space: null,
          state: 'ready',
          demo: false,
          days: [],
        ),
      );
      await f1;
      expect(provider.weather?.plantId, 2);

      // Concurrent task completions: first listTasks snapshot lacks task 2's completion.
      repo.queueListCompleter();
      final c1 = provider.completeTask(1);
      await Future<void>.delayed(Duration.zero);
      repo.queueListCompleter();
      final c2 = provider.completeTask(2);
      await Future<void>.delayed(Duration.zero);

      // Complete second snapshot first (both done), then older snapshot (only 1 done).
      repo.listCompleters[1].complete([
        _copyWithStatus(taskA, 'Completed'),
        _copyWithStatus(taskB, 'Completed'),
      ]);
      repo.listCompleters[0].complete([
        _copyWithStatus(taskA, 'Completed'),
        taskB,
      ]);
      await Future.wait([c1, c2]);

      expect(provider.tasks.every((t) => t.isCompleted), isTrue);
    });

    test('recurring complete sets syncWarningMessage when server list fails retry and clears when resolved', () async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      const plant = CarePlant(
        id: 1,
        name: 'Basil',
        speciesName: 'Ocimum',
        status: 'active',
      );
      final recurring = CareTask(
        id: 1,
        plantId: 1,
        plantName: 'Basil',
        plantSpecies: 'Ocimum',
        plantStatus: 'active',
        title: 'Siram rutin',
        actionType: CareActionTypes.watering,
        dueDate: today,
        repeatEvery: 2,
        repeatLabel: 'Every 2 days',
        instructions: '',
        status: 'Pending',
        completedAt: null,
        overdue: false,
      );

      final repo = FakeCareTaskRepository(plants: [plant], tasks: [recurring]);
      final provider = PlantCareProvider(repo);
      await provider.loadAll();

      repo.failList = true;
      final prevCalls = repo.listCalls;
      final res = await provider.completeTask(1);
      expect(res.nextId, isNotNull);
      // 1 initial refresh attempt + 1 retry = 2 calls.
      expect(repo.listCalls - prevCalls, 2);
      expect(provider.syncWarningMessage, isNotNull);
      expect(provider.tasks.first.isCompleted, isTrue);

      repo.failList = false;
      await provider.loadAll();
      expect(provider.syncWarningMessage, isNull);
      expect(provider.tasks.length, 2);
    });
  });
}

CareTask _copyWithStatus(CareTask t, String status) {
  return CareTask(
    id: t.id,
    plantId: t.plantId,
    plantName: t.plantName,
    plantSpecies: t.plantSpecies,
    plantStatus: t.plantStatus,
    title: t.title,
    actionType: t.actionType,
    dueDate: t.dueDate,
    repeatEvery: t.repeatEvery,
    repeatLabel: t.repeatLabel,
    instructions: t.instructions,
    status: status,
    completedAt: status == 'Completed' ? DateTime(2026, 12, 9) : null,
    overdue: false,
  );
}

class _RaceFakeRepository extends FakeCareTaskRepository {
  final Map<int, Completer<CareWeather>> weatherCompleters = {};
  final List<Completer<List<CareTask>>> listCompleters = [];

  _RaceFakeRepository({super.plants, super.tasks});

  void queueListCompleter() {
    listCompleters.add(Completer<List<CareTask>>());
  }

  @override
  Future<CareWeather> getWeather(int plantId) {
    final c = weatherCompleters.remove(plantId);
    if (c != null) return c.future;
    return super.getWeather(plantId);
  }

  @override
  Future<List<CareTask>> listTasks() {
    if (listCompleters.isNotEmpty && listCalls > 0) {
      final index = listCalls - 1;
      if (index < listCompleters.length) {
        listCalls++;
        return listCompleters[index].future;
      }
    }
    return super.listTasks();
  }
}
