import '../entities/growing_space.dart';
import '../entities/growing_space_input.dart';
import '../entities/location_option.dart';

abstract class GardenSetupRepository {
  Future<List<GrowingSpace>> getGrowingSpaces();

  Future<GrowingSpace> getGrowingSpace(int id);

  Future<GrowingSpace> createGrowingSpace(GrowingSpaceInput input);

  Future<GrowingSpace> updateGrowingSpace(int id, GrowingSpaceInput input);

  Future<void> deleteGrowingSpace(int id);

  Future<List<LocationOption>> searchLocations(String query);
}
