import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../../core/network/api_exception.dart';
import '../../domain/entities/check_in.dart';
import '../../domain/entities/plant.dart';
import '../../domain/entities/plant_photo.dart';
import '../../domain/repositories/my_plants_repository.dart';
import 'my_plants_provider.dart';

/// State of one plant's page: the plant, its photo diary and check-ins.
///
/// Check-ins and deletes are optimistic: the screen changes immediately and
/// rolls back with an error message if the server refuses. A rollback only
/// undoes its own change, so two quick actions never undo each other.
class PlantDetailProvider extends ChangeNotifier {
  final MyPlantsRepository _repository;
  final int plantId;

  /// Kept in sync so the list is already right when the user goes back.
  final MyPlantsProvider? _list;

  /// The list's session when this page opened; after a logout the list
  /// belongs to someone else and is no longer updated from here.
  late final int? _listSession;

  PlantDetailProvider(this._repository, this.plantId, {this._list}) {
    _listSession = _list?.session;
  }

  LoadState _state = LoadState.idle;
  String? _error;
  Plant? _plant;
  List<PlantPhoto> _photos = const [];
  List<CheckIn> _checkIns = const [];
  bool _busy = false;
  int _tempId = 0;
  bool _disposed = false;

  /// Bumped by every local change, so an older [load] never overwrites it.
  int _changes = 0;

  LoadState get state => _state;
  String? get error => _error;
  Plant? get plant => _plant;
  List<PlantPhoto> get photos => List.unmodifiable(_photos);
  List<CheckIn> get checkIns => List.unmodifiable(_checkIns);

  /// True while a stage change or photo upload is being sent.
  bool get busy => _busy;

  /// Today's check-in, if any (the server allows one per day).
  CheckIn? get todaysCheckIn {
    final now = DateTime.now();
    for (final c in _checkIns) {
      if (c.checkedOn.year == now.year &&
          c.checkedOn.month == now.month &&
          c.checkedOn.day == now.day) {
        return c;
      }
    }
    return null;
  }

  Future<void> load() async {
    final changesBefore = _changes;
    _state = _plant == null ? LoadState.loading : _state;
    _error = null;
    _notify();
    try {
      final results = await Future.wait([
        _repository.fetchPlant(plantId),
        _repository.fetchPhotos(plantId),
        _repository.fetchCheckIns(plantId),
      ]);
      // Something was saved while this was loading: that is newer, keep it.
      if (_changes == changesBefore || _plant == null) {
        _plant = results[0] as Plant;
        _photos = results[1] as List<PlantPhoto>;
        _checkIns = results[2] as List<CheckIn>;
        _syncList(_plant!);
      }
      _state = LoadState.ready;
    } on ApiException catch (e) {
      _error = e.message;
      _state = _plant == null ? LoadState.error : LoadState.ready;
    }
    _notify();
  }

  bool get _listIsOurs => _list != null && _list.session == _listSession;

  void _syncList(Plant plant) {
    if (_listIsOurs) _list!.upsert(plant);
  }

  void _setPlant(Plant plant) {
    _changes++;
    _plant = plant;
    _syncList(plant);
  }

  // --- check-ins (optimistic) ------------------------------------------------

  Future<void> addCheckIn(PlantCondition condition, {String note = ''}) async {
    final plant = _plant;
    if (plant == null) return;
    final now = DateTime.now();
    final pending = CheckIn(
      id: --_tempId,
      condition: condition,
      note: note.trim(),
      checkedOn: DateTime(now.year, now.month, now.day),
      createdAt: now,
    );
    _checkIns = [pending, ..._checkIns];
    _setPlant(
      plant.copyWith(
        latestCondition: condition,
        checkInCount: plant.checkInCount + 1,
      ),
    );
    _notify();
    try {
      final saved = await _repository.addCheckIn(
        plantId,
        condition,
        note: note,
      );
      _changes++;
      _checkIns = [for (final c in _checkIns) c.id == pending.id ? saved : c];
    } on ApiException {
      // Undo only this check-in; anything else that changed meanwhile stays.
      _checkIns = _checkIns.where((c) => c.id != pending.id).toList();
      final current = _plant!;
      _setPlant(
        _withLatestCheckIn(current, _checkIns, current.checkInCount - 1),
      );
      _notify();
      rethrow;
    }
    _notify();
    // "Needs attention" depends on the latest check-in, which the server just saved.
    if (_listIsOurs) unawaited(_list!.refreshStats());
  }

  Future<void> deleteCheckIn(int checkInId) async {
    final plant = _plant;
    if (plant == null || checkInId < 0) return;
    final index = _checkIns.indexWhere((c) => c.id == checkInId);
    if (index == -1) return;
    final removed = _checkIns[index];
    _checkIns = [..._checkIns]..removeAt(index);
    _setPlant(_withLatestCheckIn(plant, _checkIns, plant.checkInCount - 1));
    _notify();
    try {
      await _repository.deleteCheckIn(plantId, checkInId);
    } on ApiException {
      final restored = [..._checkIns]
        ..insert(math.min(index, _checkIns.length), removed);
      _checkIns = restored;
      final current = _plant!;
      _setPlant(
        _withLatestCheckIn(current, _checkIns, current.checkInCount + 1),
      );
      _notify();
      rethrow;
    }
    if (_listIsOurs) unawaited(_list!.refreshStats());
  }

  static Plant _withLatestCheckIn(
    Plant plant,
    List<CheckIn> checkIns,
    int count,
  ) {
    return checkIns.isEmpty
        ? plant.copyWith(
            clearLatestCondition: true,
            checkInCount: math.max(0, count),
          )
        : plant.copyWith(
            latestCondition: checkIns.first.condition,
            checkInCount: math.max(0, count),
          );
  }

  // --- photos ------------------------------------------------------------------

  Future<void> addPhoto(PhotoUpload photo, {String caption = ''}) {
    return _whileBusy(() async {
      final saved = await _repository.addPhoto(
        plantId,
        photo,
        caption: caption,
      );
      _photos = [saved, ..._photos];
      final plant = _plant!;
      _setPlant(
        plant.copyWith(
          coverPhotoUrl: saved.url,
          photoCount: plant.photoCount + 1,
        ),
      );
    });
  }

  /// Removes the photo at once; puts it back and rethrows if the server refuses.
  Future<void> deletePhoto(int photoId) async {
    final plant = _plant;
    if (plant == null) return;
    final index = _photos.indexWhere((p) => p.id == photoId);
    if (index == -1) return;
    final removed = _photos[index];
    _changes++;
    _photos = [..._photos]..removeAt(index);
    _notify();
    try {
      await _repository.deletePhoto(plantId, photoId);
    } on ApiException {
      _changes++;
      _photos = [..._photos]..insert(math.min(index, _photos.length), removed);
      _notify();
      rethrow;
    }
    // The photo is gone on the server. The cover is the newest photo, so
    // reload the plant for the new one; if that fails, just fix the count.
    try {
      _setPlant(await _repository.fetchPlant(plantId));
    } on ApiException {
      final current = _plant!;
      _setPlant(
        current.copyWith(photoCount: math.max(0, current.photoCount - 1)),
      );
    }
    _notify();
  }

  // --- stage -------------------------------------------------------------------

  /// Throws only if the stage itself was not saved.
  Future<void> changeStage(
    GrowthStage stage,
    PhotoUpload photo, {
    String caption = '',
  }) {
    return _whileBusy(() async {
      final updated = await _repository.changeStage(
        plantId,
        stage,
        photo: photo,
        caption: caption,
      );
      _setPlant(updated);
      try {
        _photos = await _repository.fetchPhotos(plantId);
      } on ApiException {
        // The stage is saved; the diary catches up on the next reload.
      }
    });
  }

  /// After the edit form saved the plant.
  void replacePlant(Plant plant) {
    _setPlant(plant);
    _notify();
  }

  Future<void> _whileBusy(Future<void> Function() action) async {
    _busy = true;
    _notify();
    try {
      await action();
    } finally {
      _busy = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
