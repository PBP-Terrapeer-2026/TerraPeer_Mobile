import '../../../../core/network/api_client.dart';
import '../../domain/entities/plant_photo.dart';

/// Raw calls to `/api/v1/my-plants/` (see the Django API docs at
/// `/api/v1/docs/`). Returns decoded JSON; the repository converts it.
class MyPlantsRemoteDataSource {
  static const _base = '/my-plants';

  final ApiClient _api;

  MyPlantsRemoteDataSource(this._api);

  static UploadFile _file(PhotoUpload photo) =>
      UploadFile(field: 'photo', filename: photo.filename, bytes: photo.bytes);

  Future<dynamic> list(Map<String, String> query) =>
      _api.get('$_base/', query: query);

  Future<dynamic> stats() => _api.get('$_base/stats/');

  Future<dynamic> detail(int id) => _api.get('$_base/$id/');

  Future<dynamic> create(Map<String, String> fields, {PhotoUpload? photo}) {
    return _api.multipart(
      'POST',
      '$_base/',
      fields: fields,
      files: [if (photo != null) _file(photo)],
    );
  }

  Future<dynamic> update(int id, Map<String, dynamic> body) =>
      _api.put('$_base/$id/', body: body);

  Future<void> delete(int id) => _api.delete('$_base/$id/');

  Future<void> bulkDelete(List<int> ids) =>
      _api.post('$_base/bulk-delete/', body: {'ids': ids});

  Future<dynamic> changeStage(
    int id,
    String stage,
    PhotoUpload photo,
    String caption,
  ) {
    return _api.multipart(
      'POST',
      '$_base/$id/stage/',
      fields: {'growth_stage': stage, 'caption': caption},
      files: [_file(photo)],
    );
  }

  Future<dynamic> photos(int id) => _api.get('$_base/$id/photos/');

  Future<dynamic> addPhoto(int id, PhotoUpload photo, String caption) {
    return _api.multipart(
      'POST',
      '$_base/$id/photos/',
      fields: {'caption': caption},
      files: [_file(photo)],
    );
  }

  Future<void> deletePhoto(int id, int photoId) =>
      _api.delete('$_base/$id/photos/$photoId/');

  Future<dynamic> checkIns(int id) => _api.get('$_base/$id/check-ins/');

  Future<dynamic> addCheckIn(int id, String condition, String note) {
    return _api.post(
      '$_base/$id/check-ins/',
      body: {'condition': condition, 'note': note},
    );
  }

  Future<void> deleteCheckIn(int id, int checkInId) =>
      _api.delete('$_base/$id/check-ins/$checkInId/');

  Future<dynamic> recap(int id) => _api.get('$_base/$id/recap/');

  Future<dynamic> species(String q) =>
      _api.get('$_base/species/', query: {'q': q});
}
