import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../../domain/entities/care_task.dart';
import '../models/care_plant_model.dart';
import '../models/care_task_model.dart';
import '../models/care_weather_model.dart';

/// Data source remote modul Plant Care yang terhubung ke `/api/v1/care-tasks/*`.
/// Semua request memakai [ApiClient] bersama (otomatis kirim token auth & ubah error DRF ke [ApiException]).
class CareTaskRemoteDataSource {
  final ApiClient _api;

  const CareTaskRemoteDataSource(this._api);

  Future<List<CareTaskModel>> listTasks() async {
    final decoded = await _api.get('/care-tasks/');
    return _extractList(decoded)
        .map(CareTaskModel.fromJson)
        .toList();
  }

  Future<List<CarePlantModel>> listPlants() async {
    final decoded = await _api.get('/my-plants/');
    return _extractList(decoded)
        .map(CarePlantModel.fromJson)
        .toList();
  }

  Future<List<CareSpaceModel>> listSpaces() async {
    final decoded = await _api.get('/spaces/');
    return _extractList(decoded)
        .map(CareSpaceModel.fromJson)
        .toList();
  }

  Future<CareTaskModel> createTask(CareTaskDraft draft) async {
    final json = await _api.post(
      '/care-tasks/',
      body: CareTaskModel.toPayloadJson(draft),
    );
    return CareTaskModel.fromJson(_expectMap(json));
  }

  Future<CareTaskModel> updateTask(int id, CareTaskDraft draft) async {
    final json = await _api.patch(
      '/care-tasks/$id/',
      body: CareTaskModel.toPayloadJson(draft),
    );
    return CareTaskModel.fromJson(_expectMap(json));
  }

  Future<void> deleteTask(int id) async {
    await _api.delete('/care-tasks/$id/');
  }

  // Django menandai tugas selesai & otomatis membuat tugas berulang berikutnya jika `repeat_every` terisi.
  Future<CompleteTaskResultModel> completeTask(int id) async {
    final json = await _api.post('/care-tasks/$id/complete/');
    return CompleteTaskResultModel.fromJson(_expectMap(json));
  }

  // Membatalkan status selesai; Django ikut menghapus jadwal berulang yang baru dibuat tadi.
  Future<UndoTaskResultModel> undoTask(int id) async {
    final json = await _api.post('/care-tasks/$id/undo/');
    return UndoTaskResultModel.fromJson(_expectMap(json));
  }

  // Mengambil prakiraan cuaca harian Open-Meteo dari backend berdasarkan lokasi ruang tanam tanaman.
  Future<CareWeatherModel> getWeather(int plantId) async {
    final json = await _api.get(
      '/care-tasks/weather/',
      query: {'plant': '$plantId'},
    );
    return CareWeatherModel.fromJson(_expectMap(json));
  }

  // Menghubungkan tanaman ke `GrowingSpace` tertentu agar prakiraan cuaca sesuai lokasinya.
  Future<CareSpaceModel?> setCareSpace({
    required int plantId,
    required int? growingSpaceId,
  }) async {
    final json = await _api.post(
      '/care-tasks/space/',
      body: {
        'plant': plantId,
        'growing_space': growingSpaceId,
      },
    );
    final map = _expectMap(json);
    final rawSpace = map['space'];
    if (rawSpace is Map) {
      return CareSpaceModel.fromJson(Map<String, dynamic>.from(rawSpace));
    }
    return null;
  }

  // Parsing defensif: mendukung respons JSON berupa List langsung maupun format paginasi DRF (`{results: [...]}`).
  List<Map<String, dynamic>> _extractList(dynamic decoded) {
    final records = decoded is List
        ? decoded
        : (decoded is Map<String, dynamic> ? decoded['results'] : null);
    if (records is! List) {
      throw const ApiException(message: 'Format respons API tidak valid.');
    }
    return records
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Map<String, dynamic> _expectMap(dynamic decoded) {
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    throw const ApiException(message: 'Format respons API tidak valid.');
  }
}
