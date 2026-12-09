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
/// rolls back with an error message if the server refuses.
class PlantDetailProvider extends ChangeNotifier {
  final MyPlantsRepository _repository;
  final int plantId;

  /// Kept in sync so the list is already right when the user goes back.
  final MyPlantsProvider? _list;

  PlantDetailProvider(this._repository, this.plantId, {MyPlantsProvider? list}) : _list = list;

  LoadState _state = LoadState.idle;
  String? _error;
  Plant? _plant;
  List<PlantPhoto> _photos = const [];
  List<CheckIn> _checkIns = const [];
  bool _busy = false;
  int _tempId = 0;
  bool _disposed = false;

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
      if (c.checkedOn.year == now.year && c.checkedOn.month == now.month && c.checkedOn.day == now.day) {
        return c;
      }
    }
    return null;
  }

  Future<void> load() async {
    _state = _plant == null ? LoadState.loading : _state;
    _error = null;
    _notify();
    try {
      final results = await Future.wait([
        _repository.fetchPlant(plantId),
        _repository.fetchPhotos(plantId),
        _repository.fetchCheckIns(plantId),
      ]);
      _plant = results[0] as Plant;
      _photos = results[1] as List<PlantPhoto>;
      _checkIns = results[2] as List<CheckIn>;
      _state = LoadState.ready;
      _list?.upsert(_plant!);
    } on ApiException catch (e) {
      _error = e.message;
      _state = _plant == null ? LoadState.error : LoadState.ready;
    }
    _notify();
  }

  void _setPlant(Plant plant) {
    _plant = plant;
    _list?.upsert(plant);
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
    final checkInsBefore = _checkIns;
    _checkIns = [pending, ..._checkIns];
    _setPlant(plant.copyWith(latestCondition: condition, checkInCount: plant.checkInCount + 1));
    _notify();
    try {
      final saved = await _repository.addCheckIn(plantId, condition, note: note);
      _checkIns = [for (final c in _checkIns) c.id == pending.id ? saved : c];
    } on ApiException {
      _checkIns = checkInsBefore;
      _setPlant(plant);
      _notify();
      rethrow;
    }
    _notify();
  }

  Future<void> deleteCheckIn(int checkInId) async {
    final plant = _plant;
    if (plant == null || checkInId < 0) return;
    final before = _checkIns;
    _checkIns = _checkIns.where((c) => c.id != checkInId).toList();
    _setPlant(_withLatestCheckIn(plant, _checkIns));
    _notify();
    try {
      await _repository.deleteCheckIn(plantId, checkInId);
    } on ApiException {
      _checkIns = before;
      _setPlant(plant);
      _notify();
      rethrow;
    }
  }

  static Plant _withLatestCheckIn(Plant plant, List<CheckIn> checkIns) {
    return checkIns.isEmpty
        ? plant.copyWith(clearLatestCondition: true, checkInCount: 0)
        : plant.copyWith(latestCondition: checkIns.first.condition, checkInCount: checkIns.length);
  }

  // --- photos ------------------------------------------------------------------

  Future<void> addPhoto(PhotoUpload photo, {String caption = ''}) {
    return _whileBusy(() async {
      final saved = await _repository.addPhoto(plantId, photo, caption: caption);
      _photos = [saved, ..._photos];
      final plant = _plant!;
      _setPlant(plant.copyWith(coverPhotoUrl: saved.url, photoCount: plant.photoCount + 1));
    });
  }

  /// Removes the photo at once; puts it back and rethrows if the server refuses.
  Future<void> deletePhoto(int photoId) async {
    final plant = _plant;
    if (plant == null) return;
    final before = _photos;
    _photos = _photos.where((p) => p.id != photoId).toList();
    _notify();
    try {
      await _repository.deletePhoto(plantId, photoId);
      // The cover is the newest photo; reload the plant to get the new one.
      _setPlant(await _repository.fetchPlant(plantId));
    } on ApiException {
      _photos = before;
      _notify();
      rethrow;
    }
    _notify();
  }

  // --- stage -------------------------------------------------------------------

  Future<void> changeStage(GrowthStage stage, PhotoUpload photo, {String caption = ''}) {
    return _whileBusy(() async {
      final updated = await _repository.changeStage(plantId, stage, photo: photo, caption: caption);
      _setPlant(updated);
      _photos = await _repository.fetchPhotos(plantId);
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
