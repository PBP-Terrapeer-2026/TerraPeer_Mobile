import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../../domain/entities/journal_entry.dart';
import '../../domain/entities/journal_evaluation.dart';
import '../../domain/entities/journal_plant.dart';
import '../../domain/entities/journal_weather_snapshot.dart';
import '../models/journal_entry_model.dart';
import '../models/journal_evaluation_model.dart';
import '../models/journal_plant_model.dart';

class JournalRemoteDataSource {
  final ApiClient _api;

  const JournalRemoteDataSource(this._api);

  Future<List<JournalEntry>> listEntries({
    String? search,
    String? plant,
    String? entryType,
    String? period,
    String? ordering,
  }) async {
    final query = <String, String>{};
    if (search != null && search.trim().isNotEmpty) {
      query['search'] = search.trim();
    }
    if (plant != null && plant.trim().isNotEmpty) {
      query['plant'] = plant.trim();
    }
    if (entryType != null && entryType.trim().isNotEmpty) {
      query['entry_type'] = entryType.trim();
    }
    if (period != null && period.trim().isNotEmpty) {
      query['period'] = period.trim();
    }
    if (ordering != null && ordering.trim().isNotEmpty) {
      query['ordering'] = ordering.trim();
    }

    final decoded = await _api.get(
      '/journal-entries/',
      query: query.isEmpty ? null : query,
    );
    return _extractList(decoded).map(JournalEntryModel.fromJson).toList();
  }

  Future<List<JournalPlant>> listPlants() async {
    final decoded = await _api.get('/my-plants/');
    return _extractList(decoded).map(JournalPlantModel.fromJson).toList();
  }

  Future<JournalEntry> createEntry(JournalEntryDraft draft) async {
    final json = await _api.post(
      '/journal-entries/',
      body: JournalEntryModel.toPayloadJson(draft),
    );
    return JournalEntryModel.fromJson(_expectMap(json));
  }

  Future<JournalEntry> updateEntry(int id, JournalEntryDraft draft) async {
    final json = await _api.patch(
      '/journal-entries/$id/',
      body: JournalEntryModel.toPayloadJson(draft),
    );
    return JournalEntryModel.fromJson(_expectMap(json));
  }

  Future<void> deleteEntry(int id) async {
    await _api.delete('/journal-entries/$id/');
  }

  Future<JournalEvaluation> getEvaluation(String month) async {
    final json = await _api.get(
      '/journal-entries/evaluation/',
      query: {'month': month},
    );
    return JournalEvaluationModel.fromJson(_expectMap(json));
  }

  Future<JournalWeatherSnapshot?> getPlantWeatherSnapshot(int plantId) async {
    try {
      final json = await _api.get(
        '/care-tasks/weather/',
        query: {'plant': '$plantId'},
      );
      final map = _expectMap(json);
      final spaceMap = map['space'];
      final spaceName = spaceMap is Map ? spaceMap['name'] as String? : null;

      final days = map['days'];
      if (days is! List || days.isEmpty) {
        if (spaceName == null || spaceName.isEmpty) return null;
        return JournalWeatherSnapshot(
          condition: JournalWeatherCondition.sunny,
          summaryText: '',
          spaceName: spaceName,
          isLive: false,
        );
      }
      final first = Map<String, dynamic>.from(days.first as Map);
      final high = first['high'] as num?;
      final low = first['low'] as num?;
      final temp = high ?? low;
      final label = (first['label'] as String?) ?? 'Sunny';
      final icon = (first['icon'] as String?) ?? 'sun';

      final condition = _mapWeatherCondition(label, icon);
      final summaryText = temp != null ? '${temp.round()}° · $label' : label;

      return JournalWeatherSnapshot(
        temperatureCelsius: temp,
        condition: condition,
        summaryText: summaryText,
        spaceName: spaceName,
        isLive: true,
      );
    } on ApiException {
      return null;
    } catch (_) {
      return null;
    }
  }

  JournalWeatherCondition _mapWeatherCondition(String label, String icon) {
    final lower = label.toLowerCase();
    if (lower.contains('partly')) return JournalWeatherCondition.partlyCloudy;
    if (lower.contains('thunder') || lower.contains('storm')) {
      return JournalWeatherCondition.stormy;
    }
    if (lower.contains('drizzle') || lower.contains('light rain')) {
      return JournalWeatherCondition.lightRain;
    }
    if (lower.contains('rain')) return JournalWeatherCondition.heavyRain;
    if (lower.contains('fog')) return JournalWeatherCondition.foggy;
    if (lower.contains('cloud') || icon == 'cloud') {
      return JournalWeatherCondition.cloudy;
    }
    if (icon == 'cloudsun') return JournalWeatherCondition.partlyCloudy;
    if (icon == 'rain') return JournalWeatherCondition.lightRain;
    return JournalWeatherCondition.sunny;
  }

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
