import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:terrapeer_mobile/core/network/api_client.dart';
import 'package:terrapeer_mobile/core/storage/token_storage.dart';
import 'package:terrapeer_mobile/features/garden_setup/data/datasources/garden_setup_remote_data_source.dart';
import 'package:terrapeer_mobile/features/garden_setup/data/models/growing_space_model.dart';
import 'package:terrapeer_mobile/features/garden_setup/domain/entities/growing_space_input.dart';
import 'package:terrapeer_mobile/features/garden_setup/domain/entities/location_option.dart';

void main() {
  const location = LocationOption(
    id: 1642911,
    name: 'Jakarta',
    region: 'DKI Jakarta',
    country: 'Indonesia',
    latitude: -6.2,
    longitude: 106.816666,
    timezone: 'Asia/Jakarta',
  );

  test('GrowingSpaceInput includes required location fields', () {
    const input = GrowingSpaceInput(
      name: 'Balkon selatan',
      environment: 'outdoor',
      spaceType: 'balcony',
      location: location,
      sunlightRange: '4-6',
      lightExposure: 'direct',
      growingMedium: 'soil_mix',
      rainAccess: 'exposed',
      supportAvailable: 'yes',
      potCapacity: 6,
      careAvailability: 'daily',
    );

    final json = GrowingSpaceModel.toRequestJson(input);

    expect(json['name'], 'Balkon selatan');
    expect(json['geocoding_id'], 1642911);
    expect(json['city'], 'Jakarta');
    expect(json['latitude'], '-6.200000');
    expect(json['longitude'], '106.816666');
    expect(json['timezone'], 'Asia/Jakarta');
    expect(json['pot_capacity'], 6);
    expect(json.containsKey('id'), isFalse);
  });

  test('Location search uses authenticated API endpoint', () async {
    final api = ApiClient(
      tokenStorage: InMemoryTokenStorage(token: 'test-token'),
      httpClient: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/v1/locations/search/');
        expect(request.url.queryParameters['q'], 'Jakarta');
        expect(request.headers['Authorization'], 'Token test-token');

        return http.Response('''
          {
            "results": [
              {
                "id": 1642911,
                "name": "Jakarta",
                "region": "DKI Jakarta",
                "country": "Indonesia",
                "latitude": "-6.200000",
                "longitude": "106.816666",
                "timezone": "Asia/Jakarta"
              }
            ]
          }
          ''', 200);
      }),
    );

    addTearDown(api.close);

    final remote = GardenSetupRemoteDataSource(api);

    final results = await remote.searchLocations('Jakarta');

    expect(results.length, 1);
    expect(results.first.name, 'Jakarta');
    expect(results.first.latitude, -6.2);
  });

  test('Short location query does not call API', () async {
    final api = ApiClient(
      tokenStorage: InMemoryTokenStorage(),
      httpClient: MockClient((request) async {
        fail('API should not be called.');
      }),
    );

    addTearDown(api.close);

    final remote = GardenSetupRemoteDataSource(api);

    final results = await remote.searchLocations('J');

    expect(results, isEmpty);
  });

  test('Growing space list handles empty response', () async {
    final api = ApiClient(
      tokenStorage: InMemoryTokenStorage(),
      httpClient: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/v1/spaces/');

        return http.Response('[]', 200);
      }),
    );

    addTearDown(api.close);

    final remote = GardenSetupRemoteDataSource(api);

    final spaces = await remote.getGrowingSpaces();

    expect(spaces, isEmpty);
  });
}
