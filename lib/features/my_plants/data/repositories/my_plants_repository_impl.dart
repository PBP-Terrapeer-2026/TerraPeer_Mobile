import '../../domain/entities/check_in.dart';
import '../../domain/entities/plant.dart';
import '../../domain/entities/plant_photo.dart';
import '../../domain/entities/plant_query.dart';
import '../../domain/entities/plant_recap.dart';
import '../../domain/entities/plant_stats.dart';
import '../../domain/entities/species_suggestion.dart';
import '../../domain/repositories/my_plants_repository.dart';
import '../datasources/my_plants_remote_data_source.dart';
import '../models/my_plants_json.dart';

class MyPlantsRepositoryImpl implements MyPlantsRepository {
  final MyPlantsRemoteDataSource _remote;

  MyPlantsRepositoryImpl(this._remote);

  @override
  Future<List<Plant>> fetchPlants(PlantQuery query) async => [
    for (final p in MyPlantsJson.list(
      await _remote.list(query.toQueryParameters()),
    ))
      MyPlantsJson.plant(p),
  ];

  @override
  Future<PlantStats> fetchStats() async =>
      MyPlantsJson.stats(await _remote.stats());

  @override
  Future<Plant> fetchPlant(int id) async =>
      MyPlantsJson.plant(await _remote.detail(id));

  @override
  Future<Plant> createPlant(PlantDraft draft, {PhotoUpload? photo}) async =>
      MyPlantsJson.plant(
        await _remote.create(MyPlantsJson.draftFields(draft), photo: photo),
      );

  @override
  Future<Plant> updatePlant(int id, PlantDraft draft) async =>
      MyPlantsJson.plant(
        await _remote.update(id, MyPlantsJson.draftJson(draft)),
      );

  @override
  Future<void> deletePlant(int id) => _remote.delete(id);

  @override
  Future<void> deletePlants(List<int> ids) => _remote.bulkDelete(ids);

  @override
  Future<Plant> changeStage(
    int id,
    GrowthStage stage, {
    required PhotoUpload photo,
    String caption = '',
  }) async => MyPlantsJson.plant(
    await _remote.changeStage(id, stage.value, photo, caption.trim()),
  );

  @override
  Future<List<PlantPhoto>> fetchPhotos(int plantId) async => [
    for (final p in MyPlantsJson.list(await _remote.photos(plantId)))
      MyPlantsJson.photo(p),
  ];

  @override
  Future<PlantPhoto> addPhoto(
    int plantId,
    PhotoUpload photo, {
    String caption = '',
  }) async => MyPlantsJson.photo(
    await _remote.addPhoto(plantId, photo, caption.trim()),
  );

  @override
  Future<void> deletePhoto(int plantId, int photoId) =>
      _remote.deletePhoto(plantId, photoId);

  @override
  Future<List<CheckIn>> fetchCheckIns(int plantId) async => [
    for (final c in MyPlantsJson.list(await _remote.checkIns(plantId)))
      MyPlantsJson.checkIn(c),
  ];

  @override
  Future<CheckIn> addCheckIn(
    int plantId,
    PlantCondition condition, {
    String note = '',
  }) async => MyPlantsJson.checkIn(
    await _remote.addCheckIn(plantId, condition.value, note.trim()),
  );

  @override
  Future<void> deleteCheckIn(int plantId, int checkInId) =>
      _remote.deleteCheckIn(plantId, checkInId);

  @override
  Future<PlantRecap> fetchRecap(int plantId) async =>
      MyPlantsJson.recap(await _remote.recap(plantId));

  @override
  Future<List<SpeciesSuggestion>> searchSpecies(String query) async {
    final body = MyPlantsJson.object(await _remote.species(query));
    return [
      for (final s in MyPlantsJson.list(body['results'] ?? const []))
        MyPlantsJson.species(s),
    ];
  }
}
