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
    test('supports When filter, All status filter, rain hint, and date restore',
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
      expect(provider.weatherAdviceForTask(waterToday)?.suggestSnooze, isTrue);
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
    });
  });
}
