import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../../core/network/api_exception.dart';
import '../../domain/entities/plant.dart';
import '../../domain/entities/plant_query.dart';
import '../../domain/entities/plant_stats.dart';
import '../../domain/repositories/my_plants_repository.dart';

enum LoadState { idle, loading, ready, error }

/// State of the plant list page: plants, stats, filters and selection.
///
/// Deleting is optimistic: plants leave the list at once and come back in
/// the same place if the server refuses, so the app never waits on a spinner
/// for an action that almost always succeeds.
class MyPlantsProvider extends ChangeNotifier {
  final MyPlantsRepository _repository;

  /// Waits this long after the last keystroke before searching.
  final Duration searchDebounce;

  MyPlantsProvider(
    this._repository, {
    this.searchDebounce = const Duration(milliseconds: 350),
  });

  LoadState _state = LoadState.idle;
  String? _error;
  List<Plant> _plants = const [];
  PlantStats _stats = PlantStats.empty;
  PlantQuery _query = const PlantQuery();
  final Set<int> _selected = {};
  Timer? _searchTimer;
  int _requestId = 0;
  String? _owner;
  bool _disposed = false;

  /// Bumped whenever the logged-in user changes. Work that started for the
  /// previous user checks it and drops its result instead of touching this list.
  int _session = 0;

  /// Plants being deleted or already deleted in this session. A list response
  /// that left the server before the delete must not bring them back.
  final Set<int> _hidden = {};

  LoadState get state => _state;
  String? get error => _error;
  List<Plant> get plants => List.unmodifiable(_plants);
  PlantStats get stats => _stats;
  PlantQuery get query => _query;
  Set<int> get selected => Set.unmodifiable(_selected);
  bool get isSelecting => _selected.isNotEmpty;
  int get session => _session;

  /// Called whenever the logged-in user changes; never shows one account's
  /// plants to the next. Runs while Provider rebuilds, so it does not notify:
  /// the next page that opens the list loads it fresh.
  void setOwner(String? username) {
    if (username == _owner) return;
    _owner = username;
    _session++;
    _searchTimer?.cancel();
    _requestId++;
    _state = LoadState.idle;
    _error = null;
    _plants = const [];
    _stats = PlantStats.empty;
    _query = const PlantQuery();
    _selected.clear();
    _hidden.clear();
  }

  /// Loads the first time the page opens; later visits keep the list.
  Future<void> ensureLoaded() async {
    if (_state == LoadState.idle) await refresh();
  }

  Future<void> refresh() async {
    final request = ++_requestId;
    _state = _plants.isEmpty ? LoadState.loading : _state;
    _error = null;
    _notify();
    try {
      final results = await Future.wait([
        _repository.fetchPlants(_query),
        _repository.fetchStats(),
      ]);
      if (request != _requestId) {
        return; // a newer search (or another user) already answered
      }
      _plants = (results[0] as List<Plant>)
          .where((p) => !_hidden.contains(p.id))
          .toList();
      _stats = results[1] as PlantStats;
      _selected.removeWhere((id) => !_plants.any((p) => p.id == id));
      _state = LoadState.ready;
    } on ApiException catch (e) {
      if (request != _requestId) return;
      _error = e.message;
      _state = _plants.isEmpty ? LoadState.error : LoadState.ready;
    }
    _notify();
  }

  void search(String text) {
    if (text == _query.search) return;
    _query = _query.copyWith(search: text);
    _searchTimer?.cancel();
    _searchTimer = Timer(searchDebounce, refresh);
    _notify();
  }

  Future<void> applyQuery(PlantQuery query) async {
    if (query == _query) return;
    _searchTimer?.cancel();
    _query = query;
    await refresh();
  }

  Future<void> clearFilters() => applyQuery(PlantQuery(sort: _query.sort));

  // --- local updates from other pages ---------------------------------------

  /// Puts a new or edited plant into the list.
  ///
  /// With the default view (no filters, newest first) the plant is placed
  /// locally. With filters or another sort order the server decides whether
  /// and where it belongs, so the list is reloaded instead.
  void upsert(Plant plant) {
    if (_hidden.contains(plant.id)) return;
    if (_query.hasFilters || _query.sort != PlantSort.newest) {
      if (_state != LoadState.idle) unawaited(refresh());
      return;
    }
    final index = _plants.indexWhere((p) => p.id == plant.id);
    _plants = index == -1
        ? [plant, ..._plants]
        : ([..._plants]..[index] = plant);
    _notify();
    unawaited(refreshStats());
  }

  /// Reloads only the summary counts, e.g. after a check-in changed whether a
  /// plant needs attention.
  Future<void> refreshStats() async {
    final session = _session;
    try {
      final stats = await _repository.fetchStats();
      if (session != _session) return;
      _stats = stats;
      _notify();
    } on ApiException {
      // Stats are a summary; the list is already correct.
    }
  }

  // --- selection -------------------------------------------------------------

  void toggleSelected(int id) {
    _selected.contains(id) ? _selected.remove(id) : _selected.add(id);
    _notify();
  }

  void selectAll() {
    _selected
      ..clear()
      ..addAll(_plants.map((p) => p.id));
    _notify();
  }

  void clearSelection() {
    _selected.clear();
    _notify();
  }

  // --- optimistic deletes ----------------------------------------------------

  /// Removes the plant at once; puts it back and rethrows if the server refuses.
  Future<void> deletePlant(int id) =>
      _deleteOptimistically({id}, () => _repository.deletePlant(id));

  /// Deletes every selected plant, or none of them.
  Future<void> deleteSelected() {
    final ids = {..._selected};
    if (ids.isEmpty) return Future.value();
    return _deleteOptimistically(
      ids,
      () => _repository.deletePlants(ids.toList()..sort()),
    );
  }

  Future<void> _deleteOptimistically(
    Set<int> ids,
    Future<void> Function() call,
  ) async {
    final session = _session;
    final removed = <(int, Plant)>[
      for (var i = 0; i < _plants.length; i++)
        if (ids.contains(_plants[i].id)) (i, _plants[i]),
    ];
    final removedPlants = [for (final (_, plant) in removed) plant];
    _hidden.addAll(ids);
    _plants = _plants.where((p) => !ids.contains(p.id)).toList();
    _selected.removeAll(ids);
    _stats = _shiftStats(_stats, removedPlants, -1);
    _notify();
    try {
      await call();
    } on ApiException {
      if (session != _session) {
        return; // another user is logged in now; nothing of theirs to restore
      }
      // Put back only what this call removed; other deletes keep their own state.
      _hidden.removeAll(ids);
      final restored = [..._plants];
      for (final (index, plant) in removed) {
        restored.insert(math.min(index, restored.length), plant);
      }
      _plants = restored;
      _stats = _shiftStats(_stats, removedPlants, 1);
      _notify();
      rethrow;
    }
    if (session == _session) unawaited(refreshStats());
  }

  static PlantStats _shiftStats(
    PlantStats stats,
    List<Plant> plants,
    int sign,
  ) => PlantStats(
    total: stats.total + sign * plants.length,
    active: stats.active + sign * plants.where((p) => !p.isFinished).length,
    finished: stats.finished + sign * plants.where((p) => p.isFinished).length,
    needsAttention:
        stats.needsAttention +
        sign * plants.where((p) => p.needsAttention).length,
  );

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _searchTimer?.cancel();
    super.dispose();
  }
}
