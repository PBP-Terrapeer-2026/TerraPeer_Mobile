import '../../../../core/network/api_exception.dart';
import '../../domain/entities/journal_entry.dart';
import '../../domain/entities/journal_evaluation.dart';
import '../../domain/entities/journal_plant.dart';
import '../../domain/entities/journal_weather_snapshot.dart';
import '../../domain/repositories/journal_repository.dart';
import '../datasources/journal_remote_data_source.dart';

class JournalRepositoryImpl implements JournalRepository {
  final JournalRemoteDataSource _remote;

  const JournalRepositoryImpl(this._remote);

  @override
  Future<List<JournalEntry>> listEntries({
    String? search,
    String? plant,
    String? entryType,
    String? period,
    String? ordering,
  }) => _remote.listEntries(
    search: search,
    plant: plant,
    entryType: entryType,
    period: period,
    ordering: ordering,
  );

  @override
  Future<List<JournalPlant>> listPlants() => _remote.listPlants();

  @override
  Future<JournalEntry> createEntry(JournalEntryDraft draft) =>
      _remote.createEntry(draft);

  @override
  Future<JournalEntry> updateEntry(int id, JournalEntryDraft draft) =>
      _remote.updateEntry(id, draft);

  @override
  Future<void> deleteEntry(int id) => _remote.deleteEntry(id);

  @override
  Future<JournalEvaluation> getEvaluation(String month) async {
    try {
      return await _remote.getEvaluation(month);
    } on ApiException catch (e) {
      if (e.statusCode != 404) rethrow;
      final parts = month.split('-');
      final year = int.tryParse(parts.first) ?? DateTime.now().year;
      final mon = parts.length > 1 ? (int.tryParse(parts[1]) ?? 1) : 1;
      final entries = await _remote.listEntries();
      return JournalEvaluation.fromEntries(entries, DateTime(year, mon, 1));
    }
  }

  @override
  Future<JournalWeatherSnapshot?> getPlantWeatherSnapshot(int plantId) =>
      _remote.getPlantWeatherSnapshot(plantId);
}
