import '../../domain/entities/growing_space.dart';
import '../../domain/entities/growing_space_input.dart';
import '../../domain/entities/location_option.dart';
import '../../domain/repositories/garden_setup_repository.dart';
import '../datasources/garden_setup_remote_data_source.dart';

class GardenSetupRepositoryImpl implements GardenSetupRepository {
  final GardenSetupRemoteDataSource _remote;

  const GardenSetupRepositoryImpl(this._remote);

  @override
  Future<List<GrowingSpace>> getGrowingSpaces() {
    return _remote.getGrowingSpaces();
  }

  @override
  Future<GrowingSpace> getGrowingSpace(int id) {
    return _remote.getGrowingSpace(id);
  }

  @override
  Future<GrowingSpace> createGrowingSpace(GrowingSpaceInput input) {
    return _remote.createGrowingSpace(input);
  }

  @override
  Future<GrowingSpace> updateGrowingSpace(int id, GrowingSpaceInput input) {
    return _remote.updateGrowingSpace(id, input);
  }

  @override
  Future<void> deleteGrowingSpace(int id) {
    return _remote.deleteGrowingSpace(id);
  }

  @override
  Future<List<LocationOption>> searchLocations(String query) {
    return _remote.searchLocations(query);
  }
}
