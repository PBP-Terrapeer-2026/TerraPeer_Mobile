import 'dart:async';
import 'dart:typed_data';

import 'package:terrapeer_mobile/core/network/api_exception.dart';
import 'package:terrapeer_mobile/features/my_plants/domain/entities/check_in.dart';
import 'package:terrapeer_mobile/features/my_plants/domain/entities/plant.dart';
import 'package:terrapeer_mobile/features/my_plants/domain/entities/plant_photo.dart';
import 'package:terrapeer_mobile/features/my_plants/domain/entities/plant_query.dart';
import 'package:terrapeer_mobile/features/my_plants/domain/entities/plant_recap.dart';
import 'package:terrapeer_mobile/features/my_plants/domain/entities/plant_stats.dart';
import 'package:terrapeer_mobile/features/my_plants/domain/entities/species_suggestion.dart';
import 'package:terrapeer_mobile/features/my_plants/domain/repositories/my_plants_repository.dart';
import 'package:terrapeer_mobile/features/my_plants/presentation/photo_picker.dart';

Plant samplePlant({
  int id = 1,
  String name = 'Tomat balkon',
  String species = 'Tomato',
  GrowthStage stage = GrowthStage.growing,
  PlantCondition? condition,
  int photoCount = 0,
  int checkInCount = 0,
}) {
  return Plant(
    id: id,
    name: name,
    speciesName: species,
    plantedOn: DateTime(2026, 11, 1),
    stage: stage,
    daysGrowing: 38,
    latestCondition: condition,
    photoCount: photoCount,
    checkInCount: checkInCount,
  );
}

/// A real 1x1 PNG, so widgets that show the picked photo can decode it.
final samplePhotoBytes = Uint8List.fromList(const [
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x04,
  0x00,
  0x00,
  0x00,
  0xB5,
  0x1C,
  0x0C,
  0x02,
  0x00,
  0x00,
  0x00,
  0x0B,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0xDA,
  0x63,
  0x64,
  0x60,
  0x00,
  0x00,
  0x00,
  0x06,
  0x00,
  0x02,
  0x30,
  0x81,
  0xD0,
  0x2F,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);
final samplePhotoUpload = PhotoUpload(
  filename: 'tanaman.png',
  bytes: samplePhotoBytes,
);

/// In-memory My Plants backend with switches to make calls fail, so tests
/// can check both the happy path and the optimistic rollbacks.
class FakeMyPlantsRepository implements MyPlantsRepository {
  final List<Plant> plants;
  final Map<int, List<PlantPhoto>> photos = {};
  final Map<int, List<CheckIn>> checkIns = {};
  final List<String> calls = [];
  final List<PlantQuery> queries = [];

  /// When set, the next write call throws it (then it is cleared).
  ApiException? failNextWrite;

  /// When set, reads throw it until cleared.
  ApiException? failReads;

  /// When set, writes wait for it before answering (to see optimistic UI).
  Completer<void>? gate;

  int _nextId = 100;

  FakeMyPlantsRepository([List<Plant>? plants])
    : plants = plants ?? [samplePlant()];

  Future<void> _write(String name) async {
    calls.add(name);
    if (gate != null) await gate!.future;
    final error = failNextWrite;
    if (error != null) {
      failNextWrite = null;
      throw error;
    }
  }

  void _read() {
    if (failReads != null) throw failReads!;
  }

  Plant _find(int id) => plants.firstWhere(
    (p) => p.id == id,
    orElse: () =>
        throw const ApiException(statusCode: 404, message: 'Not found.'),
  );

  @override
  Future<List<Plant>> fetchPlants(PlantQuery query) async {
    queries.add(query);
    _read();
    final search = query.search.toLowerCase();
    return plants.where((p) {
      if (search.isNotEmpty &&
          !p.name.toLowerCase().contains(search) &&
          !p.speciesName.toLowerCase().contains(search)) {
        return false;
      }
      if (query.status == PlantStatusFilter.active && p.isFinished) {
        return false;
      }
      if (query.status == PlantStatusFilter.finished && !p.isFinished) {
        return false;
      }
      if (query.stage != null && p.stage != query.stage) return false;
      if (query.health == HealthFilter.attention && !p.needsAttention) {
        return false;
      }
      return true;
    }).toList();
  }

  @override
  Future<PlantStats> fetchStats() async {
    _read();
    return PlantStats(
      total: plants.length,
      active: plants.where((p) => !p.isFinished).length,
      finished: plants.where((p) => p.isFinished).length,
      needsAttention: plants.where((p) => p.needsAttention).length,
    );
  }

  @override
  Future<Plant> fetchPlant(int id) async {
    _read();
    return _find(id);
  }

  @override
  Future<Plant> createPlant(PlantDraft draft, {PhotoUpload? photo}) async {
    await _write('create');
    final plant = Plant(
      id: _nextId++,
      name: draft.name.trim(),
      speciesName: draft.speciesName.trim(),
      plantedOn: draft.plantedOn,
      stage: GrowthStage.growing,
      daysGrowing: 0,
      notes: draft.notes,
      perenualSpeciesId: draft.perenualSpeciesId,
      photoCount: photo == null ? 0 : 1,
    );
    plants.insert(0, plant);
    return plant;
  }

  @override
  Future<Plant> updatePlant(int id, PlantDraft draft) async {
    await _write('update');
    final old = _find(id);
    final updated = Plant(
      id: id,
      name: draft.name.trim(),
      speciesName: draft.speciesName.trim(),
      plantedOn: draft.plantedOn,
      stage: old.stage,
      daysGrowing: old.daysGrowing,
      notes: draft.notes,
      perenualSpeciesId: draft.perenualSpeciesId,
    );
    plants[plants.indexOf(old)] = updated;
    return updated;
  }

  @override
  Future<void> deletePlant(int id) async {
    await _write('delete:$id');
    plants.removeWhere((p) => p.id == id);
  }

  @override
  Future<void> deletePlants(List<int> ids) async {
    await _write('bulk-delete:${ids.join(',')}');
    plants.removeWhere((p) => ids.contains(p.id));
  }

  @override
  Future<Plant> changeStage(
    int id,
    GrowthStage stage, {
    required PhotoUpload photo,
    String caption = '',
  }) async {
    await _write('stage:${stage.value}');
    final plant = _find(id);
    final updated = plant.copyWith(
      stage: stage,
      photoCount: plant.photoCount + 1,
    );
    plants[plants.indexOf(plant)] = updated;
    (photos[id] ??= []).insert(0, _photo(stage, PhotoKind.stage, caption));
    return updated;
  }

  PlantPhoto _photo(GrowthStage stage, PhotoKind kind, String caption) {
    final id = _nextId++;
    return PlantPhoto(
      id: id,
      url: 'https://example.test/api/v1/my-plants/1/photos/$id/image/',
      stage: stage,
      kind: kind,
      caption: caption,
      day: 38,
      createdAt: DateTime(2026, 12, 9),
    );
  }

  @override
  Future<List<PlantPhoto>> fetchPhotos(int plantId) async {
    _read();
    return [...?photos[plantId]];
  }

  @override
  Future<PlantPhoto> addPhoto(
    int plantId,
    PhotoUpload photo, {
    String caption = '',
  }) async {
    await _write('photo');
    final saved = _photo(_find(plantId).stage, PhotoKind.progress, caption);
    (photos[plantId] ??= []).insert(0, saved);
    return saved;
  }

  @override
  Future<void> deletePhoto(int plantId, int photoId) async {
    await _write('delete-photo:$photoId');
    photos[plantId]?.removeWhere((p) => p.id == photoId);
  }

  @override
  Future<List<CheckIn>> fetchCheckIns(int plantId) async {
    _read();
    return [...?checkIns[plantId]];
  }

  @override
  Future<CheckIn> addCheckIn(
    int plantId,
    PlantCondition condition, {
    String note = '',
  }) async {
    await _write('check-in:${condition.value}');
    final now = DateTime.now();
    final saved = CheckIn(
      id: _nextId++,
      condition: condition,
      note: note.trim(),
      checkedOn: DateTime(now.year, now.month, now.day),
      createdAt: now,
    );
    (checkIns[plantId] ??= []).insert(0, saved);
    return saved;
  }

  @override
  Future<void> deleteCheckIn(int plantId, int checkInId) async {
    await _write('delete-check-in:$checkInId');
    checkIns[plantId]?.removeWhere((c) => c.id == checkInId);
  }

  @override
  Future<PlantRecap> fetchRecap(int plantId) async {
    _read();
    final plant = _find(plantId);
    return PlantRecap(
      plant: plant,
      finished: plant.isFinished,
      totalDays: 38,
      stagesReached: plant.stage.index + 1,
      photoCount: 0,
      segments: [
        StageSegment(
          stage: GrowthStage.growing,
          start: plant.plantedOn,
          days: 38,
        ),
      ],
      longestStage: StageSegment(
        stage: GrowthStage.growing,
        start: plant.plantedOn,
        days: 38,
      ),
      chapters: const [],
      firstPhoto: null,
      lastPhoto: null,
      checkInTotal: 4,
      healthyPercent: 75,
      conditions: const [
        ConditionCount(condition: PlantCondition.normal, count: 3),
        ConditionCount(condition: PlantCondition.pests, count: 1),
      ],
    );
  }

  @override
  Future<List<SpeciesSuggestion>> searchSpecies(String query) async {
    calls.add('species:$query');
    return const [
      SpeciesSuggestion(
        id: 7,
        name: 'Tomato',
        scientificName: 'Solanum lycopersicum',
      ),
    ];
  }
}

/// Hands back a fixed photo instead of opening the camera.
class FakePhotoPicker implements PhotoPicker {
  final List<PhotoSource> requests = [];
  PhotoUpload? result;

  FakePhotoPicker([PhotoUpload? result]) : result = result ?? samplePhotoUpload;

  @override
  Future<PhotoUpload?> pick(PhotoSource source) async {
    requests.add(source);
    return result;
  }
}
