import '../entities/journal_entry.dart';
import '../entities/journal_evaluation.dart';
import '../entities/journal_plant.dart';
import '../entities/journal_weather_snapshot.dart';

abstract class JournalRepository {
  Future<List<JournalEntry>> listEntries({
    String? search,
    String? plant,
    String? entryType,
    String? period,
    String? ordering,
  });

  Future<List<JournalPlant>> listPlants();

  Future<JournalEntry> createEntry(JournalEntryDraft draft);

  Future<JournalEntry> updateEntry(int id, JournalEntryDraft draft);

  Future<void> deleteEntry(int id);

  Future<JournalEvaluation> getEvaluation(String month);

  Future<JournalWeatherSnapshot?> getPlantWeatherSnapshot(int plantId);
}
