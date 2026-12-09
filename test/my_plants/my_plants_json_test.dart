import 'package:flutter_test/flutter_test.dart';
import 'package:terrapeer_mobile/core/network/api_exception.dart';
import 'package:terrapeer_mobile/features/my_plants/data/models/my_plants_json.dart';
import 'package:terrapeer_mobile/features/my_plants/domain/entities/plant.dart';
import 'package:terrapeer_mobile/features/my_plants/domain/entities/plant_photo.dart';
import 'package:terrapeer_mobile/features/my_plants/domain/entities/plant_query.dart';

void main() {
  final plantJson = {
    'id': 3,
    'name': 'Cabai',
    'species_name': 'Chili pepper',
    'planted_on': '2026-11-01',
    'growth_stage': 'flowering',
    'growth_stage_label': 'Flowering',
    'status': 'active',
    'days_growing': 38,
    'notes': 'Di pot besar',
    'perenual_species_id': 12,
    'cover_photo_url': 'https://tp.test/api/v1/my-plants/3/photos/9/image/',
    'latest_condition': 'pests',
    'photo_count': 2,
    'check_in_count': 5,
    'created_at': '2026-11-01T08:00:00+07:00',
    'updated_at': '2026-12-01T08:00:00+07:00',
  };

  test('plant JSON becomes a Plant', () {
    final plant = MyPlantsJson.plant(plantJson);
    expect(plant.id, 3);
    expect(plant.stage, GrowthStage.flowering);
    expect(plant.plantedOn, DateTime(2026, 11, 1));
    expect(plant.latestCondition, PlantCondition.pests);
    expect(plant.needsAttention, isTrue);
    expect(plant.isFinished, isFalse);
    expect(plant.perenualSpeciesId, 12);
    expect(plant.photoCount, 2);
  });

  test('missing optional fields fall back safely', () {
    final plant = MyPlantsJson.plant({
      'id': 1,
      'name': 'A',
      'species_name': 'B',
      'planted_on': '2026-01-01',
      'growth_stage': 'unknown-stage',
    });
    expect(plant.stage, GrowthStage.growing);
    expect(plant.latestCondition, isNull);
    expect(plant.coverPhotoUrl, isNull);
    expect(plant.needsAttention, isFalse);
  });

  test('malformed responses throw ApiException, not a crash', () {
    expect(() => MyPlantsJson.plant('oops'), throwsA(isA<ApiException>()));
    expect(
      () => MyPlantsJson.list({'not': 'a list'}),
      throwsA(isA<ApiException>()),
    );
    expect(
      () => MyPlantsJson.plant({...plantJson, 'planted_on': 'kemarin'}),
      throwsA(isA<ApiException>()),
    );
    expect(
      () => MyPlantsJson.checkIn({
        'id': 1,
        'condition': 'sunburn',
        'created_at': '2026-12-09T08:00:00Z',
      }),
      throwsA(isA<ApiException>()),
    );
  });

  test('draft is sent with a date-only planted_on', () {
    final draft = PlantDraft(
      name: ' Cabai ',
      speciesName: 'Chili',
      plantedOn: DateTime(2026, 3, 7, 22, 15),
    );
    expect(MyPlantsJson.draftFields(draft), {
      'name': 'Cabai',
      'species_name': 'Chili',
      'planted_on': '2026-03-07',
      'notes': '',
    });
    expect(MyPlantsJson.draftJson(draft)['perenual_species_id'], isNull);
  });

  test('photo and check-in JSON', () {
    final photo = MyPlantsJson.photo({
      'id': 9,
      'url': 'https://tp.test/x',
      'stage': 'fruiting',
      'kind': 'stage',
      'caption': 'Buah pertama',
      'day': 40,
      'created_at': '2026-12-09T08:00:00Z',
    });
    expect(photo.stage, GrowthStage.fruiting);
    expect(photo.kind, PhotoKind.stage);
    expect(photo.day, 40);

    final checkIn = MyPlantsJson.checkIn({
      'id': 4,
      'condition': 'dry_soil',
      'note': '',
      'checked_on': '2026-12-09',
      'created_at': '2026-12-09T08:00:00Z',
    });
    expect(checkIn.condition, PlantCondition.drySoil);
    expect(checkIn.checkedOn, DateTime(2026, 12, 9));
    expect(checkIn.isPending, isFalse);
  });

  test('recap JSON', () {
    final recap = MyPlantsJson.recap({
      'plant': plantJson,
      'finished': false,
      'finished_on': null,
      'total_days': 38,
      'stages_reached': 2,
      'photo_count': 1,
      'segments': [
        {
          'stage': 'growing',
          'label': 'Growing',
          'start': '2026-11-01',
          'days': 20,
        },
        {
          'stage': 'flowering',
          'label': 'Flowering',
          'start': '2026-11-21',
          'days': 18,
        },
      ],
      'longest_stage': {'stage': 'growing', 'label': 'Growing', 'days': 20},
      'chapters': [
        {
          'stage': 'flowering',
          'label': 'Flowering',
          'start': '2026-11-21',
          'day': 20,
          'photos': [
            {
              'id': 9,
              'url': 'u',
              'stage': 'flowering',
              'kind': 'stage',
              'caption': '',
              'day': 20,
              'created_at': '2026-11-21T08:00:00Z',
            },
          ],
        },
      ],
      'first_photo': null,
      'last_photo': null,
      'check_in_total': 5,
      'healthy_pct': 80,
      'conditions': [
        {'value': 'normal', 'label': 'Growing normally', 'count': 4},
        {'value': 'pests', 'label': 'Pests spotted', 'count': 1},
        {'value': 'retired-option', 'label': '?', 'count': 1},
      ],
    });
    expect(recap.segments.map((s) => s.days), [20, 18]);
    expect(recap.longestStage!.stage, GrowthStage.growing);
    expect(recap.chapters.single.photos.single.id, 9);
    expect(recap.healthyPercent, 80);
    expect(recap.conditions, hasLength(2)); // unknown conditions are skipped
  });

  test('query parameters only include active filters', () {
    expect(const PlantQuery().toQueryParameters(), {'ordering': '-created_at'});
    expect(
      const PlantQuery(
        search: '  tomat ',
        status: PlantStatusFilter.finished,
        stage: GrowthStage.harvesting,
        health: HealthFilter.attention,
        sort: PlantSort.name,
      ).toQueryParameters(),
      {
        'search': 'tomat',
        'status': 'finished',
        'stage': 'harvesting',
        'health': 'attention',
        'ordering': 'name',
      },
    );
    expect(const PlantQuery(search: 'x').hasFilters, isTrue);
    expect(const PlantQuery(sort: PlantSort.name).hasFilters, isFalse);
  });

  test('a field with the wrong type is an ApiException, not a crash', () {
    expect(
      () => MyPlantsJson.plant({...plantJson, 'name': 42}),
      throwsA(isA<ApiException>()),
    );
    expect(
      () => MyPlantsJson.plant({...plantJson, 'perenual_species_id': '12'}),
      throwsA(isA<ApiException>()),
    );
  });

  test('a search of only spaces is not a filter', () {
    expect(const PlantQuery(search: '   ').hasFilters, isFalse);
    expect(
      const PlantQuery(search: '   ').toQueryParameters().containsKey('search'),
      isFalse,
    );
  });
}
