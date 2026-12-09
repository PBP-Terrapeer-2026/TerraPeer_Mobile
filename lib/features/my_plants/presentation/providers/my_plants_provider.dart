import 'dart:async';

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

  MyPlantsProvider(this._repository, {this.searchDebounce = const Duration(milliseconds: 350)});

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

  LoadState get state => _state;
  String? get error => _error;
  List<Plant> get plants => List.unmodifiable(_plants);
  PlantStats get stats => _stats;
  PlantQuery get query => _query;
  Set<int> get selected => Set.unmodifiable(_selected);
  bool get isSelecting => _selected.isNotEmpty;

  /// Called whenever the logged-in user changes; never shows one account's
  /// plants to the next. Runs while Provider rebuilds, so it does not notify:
  /// the next page that opens the list loads it fresh.
  void setOwner(String? username) {
    if (username == _owner) return;
    _owner = username;
    _searchTimer?.cancel();
    _requestId++;
    _state = LoadState.idle;
    _error = null;
    _plants = const [];
    _stats = PlantStats.empty;
    _query = const PlantQuery();
    _selected.clear();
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
      if (request != _requestId) return; // a newer search already answered
      _plants = results[0] as List<Plant>;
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

  /// Puts a new or edited plant into the list without reloading it.
  void upsert(Plant plant) {
    final index = _plants.indexWhere((p) => p.id == plant.id);
    _plants = index == -1 ? [plant, ..._plants] : ([..._plants]..[index] = plant);
    _notify();
    unawaited(_refreshStats());
  }

  Future<void> _refreshStats() async {
    try {
      _stats = await _repository.fetchStats();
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
  Future<void> deletePlant(int id) => _deleteOptimistically({id}, () => _repository.deletePlant(id));

  /// Deletes every selected plant, or none of them.
  Future<void> deleteSelected() {
    final ids = {..._selected};
    if (ids.isEmpty) return Future.value();
    return _deleteOptimistically(ids, () => _repository.deletePlants(ids.toList()..sort()));
  }

  Future<void> _deleteOptimistically(Set<int> ids, Future<void> Function() call) async {
    final before = _plants;
    final statsBefore = _stats;
    final removed = _plants.where((p) => ids.contains(p.id)).toList();
    _plants = _plants.where((p) => !ids.contains(p.id)).toList();
    _selected.removeAll(ids);
    _stats = PlantStats(
      total: _stats.total - removed.length,
      active: _stats.active - removed.where((p) => !p.isFinished).length,
      finished: _stats.finished - removed.where((p) => p.isFinished).length,
      needsAttention: _stats.needsAttention - removed.where((p) => p.needsAttention).length,
    );
    _notify();
    try {
      await call();
    } on ApiException {
      _plants = before;
      _stats = statsBefore;
      _notify();
      rethrow;
    }
  }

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
