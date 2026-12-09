import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terrapeer_mobile/core/theme/app_theme.dart';
import 'package:terrapeer_mobile/features/garden_journal/data/models/journal_entry_model.dart';
import 'package:terrapeer_mobile/features/garden_journal/domain/entities/journal_entry.dart';
import 'package:terrapeer_mobile/features/garden_journal/domain/entities/journal_evaluation.dart';
import 'package:terrapeer_mobile/features/garden_journal/domain/entities/journal_plant.dart';
import 'package:terrapeer_mobile/features/garden_journal/domain/entities/journal_weather_snapshot.dart';
import 'package:terrapeer_mobile/features/garden_journal/domain/repositories/journal_repository.dart';
import 'package:terrapeer_mobile/features/garden_journal/presentation/pages/garden_journal_page.dart';
import 'package:terrapeer_mobile/features/garden_journal/presentation/providers/garden_journal_provider.dart';

class FakeJournalRepository implements JournalRepository {
  final List<JournalEntry> _entries;
  final List<JournalPlant> _plants;
  int _nextId = 100;

  FakeJournalRepository({
    List<JournalEntry>? entries,
    List<JournalPlant>? plants,
  }) : _entries = List.of(entries ?? _defaultEntries()),
       _plants = List.of(plants ?? _defaultPlants());

  static List<JournalPlant> _defaultPlants() => const [
    JournalPlant(
      id: 1,
      name: 'Tomato 1',
      speciesName: 'Solanum lycopersicum',
      growthStage: 'fruiting',
      status: 'active',
      spaceName: 'My Balcony',
    ),
    JournalPlant(
      id: 2,
      name: 'Basil',
      speciesName: 'Ocimum basilicum',
      growthStage: 'growing',
      status: 'active',
      spaceName: 'Kitchen Sill',
    ),
  ];

  static List<JournalEntry> _defaultEntries() {
    final now = DateTime.now();

    final firstDayOfMonth = DateTime(now.year, now.month, 1);

    final secondDayOfMonth = DateTime(now.year, now.month, 2);
    return [
      JournalEntry(
        id: 1,
        plantId: 1,
        plantName: 'Tomato 1',
        plantSpecies: 'Solanum lycopersicum',
        plantStage: 'fruiting',
        entryDate: secondDayOfMonth,
        entryType: JournalEntryType.growth,
        title: 'Fruits turning orange',
        notes: 'Two tomatoes turning orange. Leaves look healthy.',
        condition: JournalPlantCondition.normal,
        weatherCondition: JournalWeatherCondition.sunny,
        weatherSummary: '31° · Sunny',
        createdAt: secondDayOfMonth,
        updatedAt: secondDayOfMonth,
      ),
      JournalEntry(
        id: 2,
        plantId: 2,
        plantName: 'Basil',
        plantSpecies: 'Ocimum basilicum',
        plantStage: 'growing',
        entryDate: firstDayOfMonth,
        entryType: JournalEntryType.harvest,
        title: 'Fresh basil leaves',
        notes: 'Harvested top stems for pasta.',
        condition: JournalPlantCondition.normal,
        harvestQuantity: 45,
        harvestUnit: 'grams',
        weatherCondition: JournalWeatherCondition.partlyCloudy,
        weatherSummary: '28° · Partly Cloudy',
        createdAt: firstDayOfMonth,
        updatedAt: firstDayOfMonth,
      ),
    ];
  }

  @override
  Future<List<JournalEntry>> listEntries({
    String? search,
    String? plant,
    String? entryType,
    String? period,
    String? ordering,
  }) async {
    return List.unmodifiable(_entries);
  }

  @override
  Future<List<JournalPlant>> listPlants() async {
    return List.unmodifiable(_plants);
  }

  @override
  Future<JournalEntry> createEntry(JournalEntryDraft draft) async {
    final plant = _plants.firstWhere((p) => p.id == draft.plantId);
    final now = DateTime.now();
    final created = JournalEntry(
      id: _nextId++,
      plantId: plant.id,
      plantName: plant.name,
      plantSpecies: plant.speciesName,
      plantStage: plant.growthStage,
      entryDate: draft.entryDate,
      entryType: draft.entryType,
      title: draft.title,
      notes: draft.notes,
      condition: draft.condition,
      harvestQuantity: draft.harvestQuantity,
      harvestUnit: draft.harvestUnit,
      weatherCondition: draft.weatherCondition,
      weatherSummary: draft.weatherSummary,
      createdAt: now,
      updatedAt: now,
    );
    _entries.insert(0, created);
    return created;
  }

  @override
  Future<JournalEntry> updateEntry(int id, JournalEntryDraft draft) async {
    final idx = _entries.indexWhere((e) => e.id == id);
    final plant = _plants.firstWhere((p) => p.id == draft.plantId);
    final old = _entries[idx];
    final updated = JournalEntry(
      id: id,
      plantId: plant.id,
      plantName: plant.name,
      plantSpecies: plant.speciesName,
      plantStage: plant.growthStage,
      entryDate: draft.entryDate,
      entryType: draft.entryType,
      title: draft.title,
      notes: draft.notes,
      condition: draft.condition,
      harvestQuantity: draft.harvestQuantity,
      harvestUnit: draft.harvestUnit,
      weatherCondition: draft.weatherCondition,
      weatherSummary: draft.weatherSummary,
      createdAt: old.createdAt,
      updatedAt: DateTime.now(),
    );
    _entries[idx] = updated;
    return updated;
  }

  @override
  Future<void> deleteEntry(int id) async {
    _entries.removeWhere((e) => e.id == id);
  }

  @override
  Future<JournalEvaluation> getEvaluation(String month) async {
    final parts = month.split('-');
    final year = int.parse(parts[0]);
    final mon = int.parse(parts[1]);
    return JournalEvaluation.fromEntries(_entries, DateTime(year, mon, 1));
  }

  @override
  Future<JournalWeatherSnapshot?> getPlantWeatherSnapshot(int plantId) async {
    final plant = _plants.firstWhere((p) => p.id == plantId);
    return JournalWeatherSnapshot(
      temperatureCelsius: 31,
      condition: JournalWeatherCondition.sunny,
      summaryText: '31° · Sunny',
      spaceName: plant.spaceName,
      isLive: true,
    );
  }
}

Widget _wrap(Widget child) {
  return MaterialApp(theme: AppTheme.light(useGoogleFonts: false), home: child);
}

void main() {
  group('JournalEntryModel', () {
    test('parses JSON and formats payload cleanly', () {
      final entry = JournalEntryModel.fromJson({
        'id': 7,
        'plant': 1,
        'plant_name': 'Tomato 1',
        'plant_species': 'Solanum lycopersicum',
        'plant_stage': 'fruiting',
        'entry_date': '2026-10-26',
        'entry_type': 'harvest',
        'title': 'First ripe harvest',
        'notes': 'Picked 4 bright tomatoes.',
        'condition': 'normal',
        'harvest_quantity': '240.00',
        'harvest_unit': 'grams',
        'weather_condition': 'sunny',
        'weather_summary': '31° · Sunny',
        'created_at': '2026-10-26T08:00:00Z',
        'updated_at': '2026-10-26T08:00:00Z',
      });

      expect(entry.id, 7);
      expect(entry.entryType, JournalEntryType.harvest);
      expect(entry.condition, JournalPlantCondition.normal);
      expect(entry.formattedHarvest, '240 grams');

      final payload = JournalEntryModel.toPayloadJson(
        JournalEntryDraft(
          plantId: 1,
          entryDate: DateTime(2026, 10, 26),
          entryType: JournalEntryType.growth,
          title: 'Fruits turning orange',
          notes: 'Leaves look healthy.',
          condition: JournalPlantCondition.wilting,
          harvestQuantity: 99,
          harvestUnit: 'grams',
          weatherCondition: JournalWeatherCondition.sunny,
          weatherSummary: '31° · Sunny',
        ),
      );

      expect(payload['entry_date'], '2026-10-26');
      expect(payload['condition'], 'wilting');
      expect(payload['harvest_quantity'], isNull);
      expect(payload['harvest_unit'], '');
    });
  });

  group('GardenJournalProvider', () {
    test('loads entries, filters by search/type, and deletes entry', () async {
      final provider = GardenJournalProvider(FakeJournalRepository());
      await provider.loadInitial();

      expect(provider.totalEntries, 2);
      expect(provider.harvestCount, 1);

      provider.setSearchQuery('orange');
      expect(provider.filteredEntries.length, 1);
      expect(provider.filteredEntries.first.title, 'Fruits turning orange');

      provider.clearFilters();
      provider.setTypeFilter(JournalEntryType.harvest);
      expect(provider.filteredEntries.length, 1);
      expect(provider.filteredEntries.first.plantName, 'Basil');

      await provider.deleteEntry(2);
      expect(provider.totalEntries, 1);
    });
  });

  group('GardenJournalPage & Form UI', () {
    testWidgets(
      'renders timeline, opens form matching mockup, and saves entry',
      (tester) async {
        tester.view.physicalSize = const Size(420, 920);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        final repo = FakeJournalRepository();
        await tester.pumpWidget(_wrap(GardenJournalPage(repository: repo)));
        await tester.pumpAndSettle();

        final now = DateTime.now();

        const months = [
          'January',
          'February',
          'March',
          'April',
          'May',
          'June',
          'July',
          'August',
          'September',
          'October',
          'November',
          'December',
        ];

        expect(
          find.text('${months[now.month - 1].toUpperCase()} ${now.year}'),
          findsOneWidget,
        );

        expect(find.text('2 entries'), findsOneWidget);
        expect(find.text('Fruits turning orange'), findsOneWidget);
        expect(find.text('Fresh basil leaves'), findsOneWidget);

        // Open New journal entry form
        await tester.tap(find.text('New entry'));
        await tester.pumpAndSettle();

        // Verify all mockup elements are present
        expect(find.text('New journal entry'), findsOneWidget);
        expect(find.text('Tomato 1'), findsOneWidget);
        expect(find.text('My Balcony · Fruiting'), findsOneWidget);
        expect(find.text('Change'), findsOneWidget);
        expect(find.text('What happened?'), findsOneWidget);
        expect(find.text('Growth'), findsOneWidget);
        expect(find.text('Flowering'), findsOneWidget);
        expect(find.text('Harvest'), findsOneWidget);
        expect(find.text('Pest / Disease'), findsOneWidget);
        expect(find.text('Other'), findsOneWidget);
        expect(find.text('Condition'), findsOneWidget);
        expect(find.text('Growing normally'), findsOneWidget);
        expect(find.text('Wilting'), findsOneWidget);
        expect(find.text('Yellow leaves'), findsOneWidget);
        expect(find.text('Pests'), findsOneWidget);
        expect(find.text('31° · Sunny'), findsOneWidget);
        expect(
          find.text('Weather snapshot saved with this entry'),
          findsOneWidget,
        );
        expect(find.text('Save entry'), findsOneWidget);

        // Select Harvest reveals Harvest details fields
        await tester.tap(find.text('Harvest'));
        await tester.pumpAndSettle();
        expect(find.text('Harvest details'), findsOneWidget);

        // Switch back to Pest / Disease, select Yellow leaves, fill title & notes, save
        await tester.tap(find.text('Pest / Disease'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Yellow leaves'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Fruits turning orange'),
          'Spot on lower leaf',
        );
        await tester.enterText(
          find.widgetWithText(
            TextFormField,
            'Two tomatoes turning orange. Leaves look healthy.',
          ),
          'Trimmed one yellow leaf.',
        );

        await tester.tap(find.text('Save entry'));
        await tester.pumpAndSettle();

        expect(find.text('Spot on lower leaf'), findsOneWidget);
        expect(
          find.text('Journal entry successfully created.'),
          findsOneWidget,
        );
      },
    );

    testWidgets('opens Evaluations screen and displays monthly stats', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(420, 920);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final repo = FakeJournalRepository();
      await tester.pumpWidget(_wrap(GardenJournalPage(repository: repo)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Evaluations'));
      await tester.pumpAndSettle();

      expect(find.text('Garden Evaluation'), findsOneWidget);
      expect(find.text('Journal activity by week'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('What went well'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('What went well'), findsOneWidget);
    });
  });
}
