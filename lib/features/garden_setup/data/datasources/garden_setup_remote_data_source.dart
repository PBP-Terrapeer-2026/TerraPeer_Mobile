import '../../../../core/network/api_client.dart';
import '../models/growing_space_model.dart';
import '../models/location_option_model.dart';
import '../../domain/entities/growing_space_input.dart';

class GardenSetupRemoteDataSource {
  final ApiClient _api;

  const GardenSetupRemoteDataSource(this._api);

  // GET /api/v1/spaces/
  Future<List<GrowingSpaceModel>> getGrowingSpaces() async {
    final response = await _api.get('/spaces/');

    final items = _extractList(response);

    return items
        .map((item) => GrowingSpaceModel.fromJson(_asMap(item)))
        .toList();
  }

  // GET /api/v1/spaces/{id}/
  Future<GrowingSpaceModel> getGrowingSpace(int id) async {
    final response = await _api.get('/spaces/$id/');

    return GrowingSpaceModel.fromJson(_asMap(response));
  }

  // POST /api/v1/spaces/
  Future<GrowingSpaceModel> createGrowingSpace(GrowingSpaceInput input) async {
    final response = await _api.post(
      '/spaces/',
      body: GrowingSpaceModel.toRequestJson(input),
    );

    return GrowingSpaceModel.fromJson(_asMap(response));
  }

  // PATCH /api/v1/spaces/{id}/
  Future<GrowingSpaceModel> updateGrowingSpace(
    int id,
    GrowingSpaceInput input,
  ) async {
    final response = await _api.patch(
      '/spaces/$id/',
      body: GrowingSpaceModel.toRequestJson(input),
    );

    return GrowingSpaceModel.fromJson(_asMap(response));
  }

  // DELETE /api/v1/spaces/{id}/
  Future<void> deleteGrowingSpace(int id) async {
    await _api.delete('/spaces/$id/');
  }

  // GET /api/v1/locations/search/?q=...
  Future<List<LocationOptionModel>> searchLocations(String query) async {
    final trimmedQuery = query.trim();

    if (trimmedQuery.length < 2) {
      return [];
    }

    final response = await _api.get(
      '/locations/search/',
      query: {'q': trimmedQuery},
    );

    final data = _asMap(response);
    final results = data['results'];

    if (results is! List) {
      throw const FormatException('Invalid location search response.');
    }

    return results
        .map((item) => LocationOptionModel.fromJson(_asMap(item)))
        .toList();
  }

  List<dynamic> _extractList(dynamic response) {
    if (response is List) {
      return response;
    }

    // Supports Django REST Framework pagination.
    if (response is Map && response['results'] is List) {
      return (response['results'] as List).cast<dynamic>();
    }

    throw const FormatException('Invalid growing spaces response.');
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) {
      return value;
    }

    if (value is Map) {
      return value.map((key, item) => MapEntry(key.toString(), item));
    }

    throw const FormatException('Invalid API response format.');
  }
}
