import 'package:material_ui/material_ui.dart';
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
  return MaterialApp(
    theme: AppTheme.light(useGoogleFonts: false),
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    builder: (context, appChild) {
      // ignore: deprecated_member_use
      return MaterialUiCompatibilityBridge(child: appChild!);
    },
    home: child,
  );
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
      'renders Figma-aligned timeline, opens form, and creates entry',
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
        expect(find.text('Monthly evaluation'), findsOneWidget);
        expect(find.text('Fruits turning orange'), findsOneWidget);
        expect(find.text('Fresh basil leaves'), findsOneWidget);

        // Open New entry form.
        await tester.tap(find.text('New entry'));
        await tester.pumpAndSettle();

        // Verify form sections matching Figma.
        expect(find.text('New entry'), findsOneWidget);
        expect(find.text('Plant'), findsOneWidget);
        expect(find.text('Tomato 1'), findsOneWidget);
        expect(find.text('Basil'), findsOneWidget);
        expect(
          find.text('Fetched from My Plants. Name is saved as history.'),
          findsOneWidget,
        );
        expect(find.text('Date'), findsOneWidget);
        expect(find.text('Entry type'), findsOneWidget);
        expect(find.text('Growth'), findsOneWidget);
        expect(find.text('Flowering'), findsOneWidget);
        expect(find.text('Harvest'), findsOneWidget);
        expect(find.text('Pest / Disease'), findsOneWidget);
        expect(find.text('Other'), findsOneWidget);
        expect(find.text('0/2000'), findsOneWidget);
        expect(find.text('Weather (optional)'), findsOneWidget);
        expect(find.text('31° · Sunny'), findsOneWidget);
        expect(find.text('Save entry'), findsOneWidget);

        // Select Harvest reveals Harvest yield fields with unit dropdown.
        await tester.tap(find.text('Harvest'));
        await tester.pumpAndSettle();
        expect(find.text('Harvest yield'), findsOneWidget);
        expect(find.text('Quantity'), findsOneWidget);
        expect(find.text('Unit'), findsOneWidget);
        expect(find.text('Select unit'), findsOneWidget);

        // Switch to Pest / Disease, enter title & notes, select condition, save.
        await tester.tap(find.text('Pest / Disease'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextFormField, 'e.g., Fruits turning orange'),
          'Spot on lower leaf',
        );
        await tester.enterText(
          find.widgetWithText(
            TextFormField,
            'e.g., Two tomatoes turning orange. Leaves look healthy.',
          ),
          'Trimmed one yellow leaf.',
        );
        await tester.pump();
        expect(find.text('24/2000'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Yellow leaves'),
          150,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.tap(find.text('Yellow leaves'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Save entry'));
        await tester.pumpAndSettle();

        expect(find.text('Spot on lower leaf'), findsOneWidget);
        expect(
          find.text('Journal entry successfully created.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'supports search, filter sheet, detail sheet, edit and delete',
      (tester) async {
        tester.view.physicalSize = const Size(420, 920);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        final repo = FakeJournalRepository();
        await tester.pumpWidget(_wrap(GardenJournalPage(repository: repo)));
        await tester.pumpAndSettle();

        // Search filters timeline.
        await tester.enterText(
          find.widgetWithText(TextField, 'Search plant or note'),
          'basil',
        );
        await tester.pumpAndSettle();
        expect(find.text('Fresh basil leaves'), findsOneWidget);
        expect(find.text('Fruits turning orange'), findsNothing);

        await tester.tap(find.byTooltip('Clear search'));
        await tester.pumpAndSettle();
        expect(find.text('Fruits turning orange'), findsOneWidget);

        // Filter sheet filters by plant.
        await tester.tap(find.text('Filters'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.text('Tomato 1'),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Apply'));
        await tester.pumpAndSettle();
        expect(find.text('Fruits turning orange'), findsOneWidget);
        expect(find.text('Fresh basil leaves'), findsNothing);

        // Open detail sheet and delete entry.
        await tester.tap(find.text('Fruits turning orange'));
        await tester.pumpAndSettle();
        expect(find.text('Edit entry'), findsOneWidget);
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
        await tester.pumpAndSettle();

        expect(
          find.text('Journal entry successfully deleted.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'supports preset and custom harvest units when creating harvest entry',
      (tester) async {
        tester.view.physicalSize = const Size(420, 920);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        final repo = FakeJournalRepository();
        await tester.pumpWidget(_wrap(GardenJournalPage(repository: repo)));
        await tester.pumpAndSettle();

        await tester.tap(find.text('New entry'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Harvest'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextFormField, 'e.g., Fruits turning orange'),
          'Weekend basket harvest',
        );
        await tester.enterText(
          find.widgetWithText(
            TextFormField,
            'e.g., Two tomatoes turning orange. Leaves look healthy.',
          ),
          'Picked ripe cherry tomatoes.',
        );

        await tester.scrollUntilVisible(
          find.text('Select unit'),
          150,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'e.g., 120'),
          '3',
        );

        // Open Unit dropdown and pick a preset first, then switch to custom.
        await tester.ensureVisible(
          find.byType(DropdownButtonFormField<String>),
        );
        await tester.tap(find.byType(DropdownButtonFormField<String>));
        await tester.pumpAndSettle();
        expect(find.text('grams'), findsOneWidget);
        expect(find.text('kilograms'), findsOneWidget);
        expect(find.text('Other (custom)'), findsOneWidget);

        await tester.tap(find.text('Other (custom)').last);
        await tester.pumpAndSettle();

        expect(find.text('Custom unit'), findsOneWidget);
        await tester.ensureVisible(
          find.widgetWithText(TextFormField, 'e.g., baskets, pods, oz'),
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'e.g., baskets, pods, oz'),
          'baskets',
        );

        await tester.tap(find.text('Save entry'));
        await tester.pumpAndSettle();

        expect(find.text('Weekend basket harvest'), findsOneWidget);
        expect(find.text('3 baskets'), findsOneWidget);
      },
    );

    testWidgets('opens Monthly evaluation screen and navigates months', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(420, 920);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final repo = FakeJournalRepository();
      await tester.pumpWidget(_wrap(GardenJournalPage(repository: repo)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Monthly evaluation'));
      await tester.pumpAndSettle();

      expect(find.text('Monthly evaluation'), findsOneWidget);
      expect(find.text('Entries'), findsAtLeastNWidgets(1));
      expect(find.text('Harvests'), findsAtLeastNWidgets(1));
      expect(find.text('Plants'), findsOneWidget);
      expect(find.text('Issues'), findsAtLeastNWidgets(1));
      expect(find.text('Activity by week'), findsOneWidget);
      expect(find.text('By plant'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Highlights'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Highlights'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text("Next month's suggestions"),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text("Next month's suggestions"), findsOneWidget);

      // Step back one month with '<' button.
      await tester.scrollUntilVisible(
        find.byTooltip('Previous month'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byTooltip('Previous month'));
      await tester.pumpAndSettle();
      expect(
        find.text('No journal entries were recorded this month.'),
        findsOneWidget,
      );
    });
  });
}
