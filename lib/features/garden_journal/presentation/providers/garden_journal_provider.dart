import 'package:flutter/foundation.dart';

import '../../../../core/network/api_exception.dart';
import '../../domain/entities/journal_entry.dart';
import '../../domain/entities/journal_evaluation.dart';
import '../../domain/entities/journal_plant.dart';
import '../../domain/entities/journal_weather_snapshot.dart';
import '../../domain/repositories/journal_repository.dart';

enum JournalPeriodFilter {
  oneMonth('1m', 'Last 30 days', 30),
  threeMonths('3m', 'Last 3 months', 90),
  sixMonths('6m', 'Last 6 months', 180),
  all('all', 'All time', null);

  final String apiValue;
  final String label;
  final int? days;

  const JournalPeriodFilter(this.apiValue, this.label, this.days);
}

class GardenJournalProvider extends ChangeNotifier {
  final JournalRepository _repository;

  GardenJournalProvider(this._repository);

  bool _disposed = false;
  int _loadGeneration = 0;
  List<JournalEntry> _entries = const [];
  List<JournalPlant> _plants = const [];
  bool _isLoading = false;
  String? _errorMessage;

  String _searchQuery = '';
  String _selectedPlantName = '';
  JournalEntryType? _selectedType;
  JournalPeriodFilter _selectedPeriod = JournalPeriodFilter.all;
  bool _newestFirst = true;

  final Set<int> _busyIds = <int>{};

  List<JournalEntry> get entries => _entries;
  List<JournalPlant> get plants => _plants;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  String get selectedPlantName => _selectedPlantName;
  JournalEntryType? get selectedType => _selectedType;
  JournalPeriodFilter get selectedPeriod => _selectedPeriod;
  bool get newestFirst => _newestFirst;

  bool isBusy(int entryId) => _busyIds.contains(entryId);

  bool get hasActiveFilters =>
      _searchQuery.isNotEmpty ||
      _selectedPlantName.isNotEmpty ||
      _selectedType != null ||
      _selectedPeriod != JournalPeriodFilter.all ||
      !_newestFirst;

  int get totalEntries => _entries.length;
  int get harvestCount =>
      _entries.where((e) => e.entryType == JournalEntryType.harvest).length;
  int get problemCount =>
      _entries.where((e) => e.entryType == JournalEntryType.issue).length;

  List<String> get plantOptions {
    final names =
        _entries
            .map((e) => e.plantName)
            .where((n) => n.isNotEmpty)
            .toSet()
            .toList()
          ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return names;
  }

  JournalEntry? get latestWeatherEntry {
    for (final entry in _entries) {
      if (entry.displayWeather.isNotEmpty) return entry;
    }
    return null;
  }

  List<JournalEntry> get filteredEntries {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final q = _searchQuery.toLowerCase();

    final list = _entries.where((entry) {
      if (q.isNotEmpty) {
        final match =
            entry.plantName.toLowerCase().contains(q) ||
            entry.title.toLowerCase().contains(q) ||
            entry.notes.toLowerCase().contains(q) ||
            entry.weatherSummary.toLowerCase().contains(q);
        if (!match) return false;
      }

      if (_selectedPlantName.isNotEmpty &&
          entry.plantName != _selectedPlantName) {
        return false;
      }

      if (_selectedType != null && entry.entryType != _selectedType) {
        return false;
      }

      final days = _selectedPeriod.days;
      if (days != null) {
        final cutoff = today.subtract(Duration(days: days - 1));
        if (entry.entryDate.isBefore(cutoff)) return false;
      }

      return true;
    }).toList();

    list.sort((a, b) {
      final cmpDate = a.entryDate.compareTo(b.entryDate);
      final cmpCreated = a.createdAt.compareTo(b.createdAt);
      final cmp = cmpDate != 0 ? cmpDate : cmpCreated;
      return _newestFirst ? -cmp : cmp;
    });

    return list;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> loadInitial() async {
    final requestId = ++_loadGeneration;

    _isLoading = true;
    _errorMessage = null;
    _notify();

    try {
      final results = await Future.wait<Object>([
        _repository.listEntries(),
        _repository.listPlants(),
      ]);

      if (_disposed || requestId != _loadGeneration) return;

      _entries = results[0] as List<JournalEntry>;
      _plants = results[1] as List<JournalPlant>;
      _errorMessage = null;
    } on ApiException catch (e) {
      if (_disposed || requestId != _loadGeneration) return;
      _errorMessage = e.message;
    } catch (_) {
      if (_disposed || requestId != _loadGeneration) return;
      _errorMessage = 'Failed to load Garden Journal entries.';
    } finally {
      if (!_disposed && requestId == _loadGeneration) {
        _isLoading = false;
        _notify();
      }
    }
  }

  Future<void> refresh() async {
    final requestId = ++_loadGeneration;

    try {
      final results = await Future.wait<Object>([
        _repository.listEntries(),
        _repository.listPlants(),
      ]);

      if (_disposed || requestId != _loadGeneration) return;

      _entries = results[0] as List<JournalEntry>;
      _plants = results[1] as List<JournalPlant>;
      _errorMessage = null;
      _notify();
    } on ApiException catch (e) {
      if (_disposed || requestId != _loadGeneration) return;

      _errorMessage = e.message;
      _notify();
    } catch (_) {
      if (_disposed || requestId != _loadGeneration) return;

      _errorMessage = 'Failed to refresh Garden Journal entries.';
      _notify();
    }
  }

  void setSearchQuery(String query) {
    final normalized = query.trim();
    if (_searchQuery == normalized) return;
    _searchQuery = normalized;
    _notify();
  }

  void setPlantFilter(String plantName) {
    if (_selectedPlantName == plantName) return;
    _selectedPlantName = plantName;
    _notify();
  }

  void setTypeFilter(JournalEntryType? type) {
    if (_selectedType == type) return;
    _selectedType = type;
    _notify();
  }

  void setPeriodFilter(JournalPeriodFilter period) {
    if (_selectedPeriod == period) return;
    _selectedPeriod = period;
    _notify();
  }

  void setSortNewestFirst(bool value) {
    if (_newestFirst == value) return;
    _newestFirst = value;
    _notify();
  }

  void clearFilters() {
    _searchQuery = '';
    _selectedPlantName = '';
    _selectedType = null;
    _selectedPeriod = JournalPeriodFilter.all;
    _newestFirst = true;
    _notify();
  }

  void _invalidatePendingLoads() {
    _loadGeneration++;
    _isLoading = false;
    _errorMessage = null;
  }

  Future<JournalEntry> createEntry(JournalEntryDraft draft) async {
    final created = await _repository.createEntry(draft);

    _invalidatePendingLoads();

    await _refreshQuietly(fallbackAdd: created);
    return created;
  }

  Future<JournalEntry> updateEntry(int id, JournalEntryDraft draft) async {
    _busyIds.add(id);
    _notify();

    try {
      final updated = await _repository.updateEntry(id, draft);

      _invalidatePendingLoads();

      await _refreshQuietly(fallbackReplace: updated);
      return updated;
    } finally {
      _busyIds.remove(id);
      _notify();
    }
  }

  Future<void> deleteEntry(int id) async {
    _busyIds.add(id);
    _notify();

    try {
      await _repository.deleteEntry(id);

      _invalidatePendingLoads();

      _entries = _entries.where((e) => e.id != id).toList();
      _notify();

      await _refreshQuietly();
    } finally {
      _busyIds.remove(id);
      _notify();
    }
  }

  Future<JournalEvaluation> loadEvaluation(String month) {
    return _repository.getEvaluation(month);
  }

  Future<JournalWeatherSnapshot?> loadPlantWeather(int plantId) {
    return _repository.getPlantWeatherSnapshot(plantId);
  }

  Future<void> _refreshQuietly({
    JournalEntry? fallbackAdd,
    JournalEntry? fallbackReplace,
  }) async {
    final requestId = ++_loadGeneration;

    try {
      final fresh = await _repository.listEntries();

      if (_disposed || requestId != _loadGeneration) return;

      _entries = fresh;
      _errorMessage = null;
    } catch (_) {
      if (_disposed || requestId != _loadGeneration) return;

      if (fallbackAdd != null) {
        _entries = [
          fallbackAdd,
          ..._entries.where((e) => e.id != fallbackAdd.id),
        ];
      } else if (fallbackReplace != null) {
        _entries = _entries
            .map((e) => e.id == fallbackReplace.id ? fallbackReplace : e)
            .toList();
      }
    }

    _notify();
  }
}
