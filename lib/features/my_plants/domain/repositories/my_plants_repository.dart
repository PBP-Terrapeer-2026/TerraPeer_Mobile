import '../entities/check_in.dart';
import '../entities/plant.dart';
import '../entities/plant_photo.dart';
import '../entities/plant_query.dart';
import '../entities/plant_recap.dart';
import '../entities/plant_stats.dart';
import '../entities/species_suggestion.dart';

/// Everything the My Plants pages need. Every method throws `ApiException`
/// on failure; the pages show its message.
abstract class MyPlantsRepository {
  Future<List<Plant>> fetchPlants(PlantQuery query);
  Future<PlantStats> fetchStats();
  Future<Plant> fetchPlant(int id);

  /// [photo] is optional and becomes the plant's first diary photo.
  Future<Plant> createPlant(PlantDraft draft, {PhotoUpload? photo});
  Future<Plant> updatePlant(int id, PlantDraft draft);
  Future<void> deletePlant(int id);

  /// Deletes all [ids] or none of them.
  Future<void> deletePlants(List<int> ids);

  /// Moving to another stage needs a [photo] of the plant now.
  Future<Plant> changeStage(
    int id,
    GrowthStage stage, {
    required PhotoUpload photo,
    String caption,
  });

  Future<List<PlantPhoto>> fetchPhotos(int plantId);
  Future<PlantPhoto> addPhoto(int plantId, PhotoUpload photo, {String caption});
  Future<void> deletePhoto(int plantId, int photoId);

  Future<List<CheckIn>> fetchCheckIns(int plantId);

  /// Throws `ApiException` with status 409 when today's check-in exists.
  Future<CheckIn> addCheckIn(
    int plantId,
    PlantCondition condition, {
    String note,
  });
  Future<void> deleteCheckIn(int plantId, int checkInId);

  Future<PlantRecap> fetchRecap(int plantId);
  Future<List<SpeciesSuggestion>> searchSpecies(String query);
}
