import 'package:flutter/foundation.dart';

import '../../../../core/network/api_exception.dart';
import '../../domain/entities/care_plant.dart';
import '../../domain/entities/care_task.dart';
import '../../domain/entities/care_weather.dart';
import '../../domain/repositories/care_task_repository.dart';
import '../widgets/care_formatters.dart';

enum CareStatusFilter { all, pending, completed }

enum CareTimeFilter { all, today, upcoming }

enum CareWeatherAdviceTone { rain, heat }

class CareWeatherAdvice {
  final String badgeText;
  final String detailMessage;
  final CareWeatherAdviceTone tone;
  final bool suggestSnooze;

  const CareWeatherAdvice({
    required this.badgeText,
    required this.detailMessage,
    required this.tone,
    required this.suggestSnooze,
  });
}

class PlantCareProvider extends ChangeNotifier {
  final CareTaskRepository _repository;
  final DateTime Function() _now;

  static DateTime _defaultNow() => DateTime.now();

  PlantCareProvider(
    this._repository, {
    int? initialPlantId,
    DateTime Function()? now,
  })  : _selectedPlantId = initialPlantId,
        _now = now ?? _defaultNow;

  bool _disposed = false;
  List<CareTask> _tasks = const [];
  List<CarePlant> _plants = const [];
  List<CareSpace> _spaces = const [];
  // Cache hasil filter+sort beserta hari lokal agar dihitung ulang otomatis saat berganti hari.
  List<CareTask>? _cachedBaseFiltered;
  DateTime? _cachedFilterDay;

  int _tasksVersion = 0;
  int _weatherRequestId = 0;
  Future<void>? _activeTaskSync;
  bool _needsAnotherSync = false;

  bool _isLoading = false;
  String? _errorMessage;
  String? _syncWarningMessage;

  String _searchQuery = '';
  CareStatusFilter _statusFilter = CareStatusFilter.pending;
  CareTimeFilter _timeFilter = CareTimeFilter.all;
  String _actionFilter = '';
  int? _selectedPlantId;
  DateTime? _selectedDate;

  final Set<int> _busyTaskIds = <int>{};

  CareWeather? _weather;
  bool _isLoadingWeather = false;
  String? _weatherError;
  bool _weatherUnavailableOnServer = false;

  List<CareTask> get tasks => _tasks;
  List<CarePlant> get plants => _plants;
  List<CareSpace> get spaces => _spaces;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get syncWarningMessage => _syncWarningMessage;
  String get searchQuery => _searchQuery;
  CareStatusFilter get statusFilter => _statusFilter;
  CareTimeFilter get timeFilter => _timeFilter;
  String get actionFilter => _actionFilter;
  int? get selectedPlantId => _selectedPlantId;
  DateTime? get selectedDate => _selectedDate;

  CareWeather? get weather => _weather;
  bool get isLoadingWeather => _isLoadingWeather;
  String? get weatherError => _weatherError;
  bool get weatherUnavailableOnServer => _weatherUnavailableOnServer;

  bool isTaskBusy(int taskId) => _busyTaskIds.contains(taskId);

  List<CarePlant> get activePlants =>
      _plants.where((plant) => plant.isActive).toList();

  CarePlant? get weatherTargetPlant {
    if (_plants.isEmpty) return null;
    if (_selectedPlantId != null) {
      for (final plant in _plants) {
        if (plant.id == _selectedPlantId) return plant;
      }
    }
    for (final plant in _plants) {
      if (plant.isActive) return plant;
    }
    return _plants.first;
  }

  bool get hasActiveFilters =>
      _searchQuery.isNotEmpty ||
      _timeFilter != CareTimeFilter.all ||
      _actionFilter.isNotEmpty ||
      _selectedPlantId != null ||
      _selectedDate != null;

  int get visibleTodoCount =>
      _baseFilteredTasks().where((t) => t.isPending).length;

  int get visibleDoneCount =>
      _baseFilteredTasks().where((t) => t.isCompleted).length;

  int get visibleAllCount => _baseFilteredTasks().length;

  int pendingCountForDate(DateTime date) {
    return _tasks
        .where((t) => t.isPending && isSameCareDay(t.dueDate, date))
        .length;
  }

  int get weatherAffectedTaskCount =>
      _baseFilteredTasks().where((t) => weatherAdviceForTask(t) != null).length;

  int get weatherSnoozeTaskCount => _baseFilteredTasks()
      .where((t) => weatherAdviceForTask(t)?.suggestSnooze == true)
      .length;

  int get weatherHeatTaskCount => _baseFilteredTasks()
      .where((t) => weatherAdviceForTask(t)?.tone == CareWeatherAdviceTone.heat)
      .length;

  // Aturan saran cuaca di sisi klien dari prakiraan Open-Meteo (tanpa endpoint ekstra):
  // peluang hujan >= 50% menyarankan tunda tugas outdoor; suhu puncak >= 32°C menyarankan pagi/sore atau tempat teduh.
  CareWeatherAdvice? weatherAdviceForTask(CareTask task) {
    if (!task.isPending ||
        _weather == null ||
        !_weather!.hasLocation ||
        _weather!.plantId != task.plantId) {
      return null;
    }
    CareWeatherDay? matched;
    for (final day in _weather!.days) {
      if (isSameCareDay(day.date, task.dueDate)) {
        matched = day;
        break;
      }
    }
    if (matched == null) return null;

    final rain = matched.rain ?? 0;
    if (rain >= 50) {
      switch (task.actionType) {
        case CareActionTypes.watering:
          return CareWeatherAdvice(
            badgeText: 'Hujan $rain% · Tunda siram?',
            detailMessage:
                'Peluang hujan $rain% hari ini. Penyiraman luar ruangan mungkin belum perlu — pertimbangkan menunda ke besok.',
            tone: CareWeatherAdviceTone.rain,
            suggestSnooze: true,
          );
        case CareActionTypes.fertilizing:
          return CareWeatherAdvice(
            badgeText: 'Hujan $rain% · Pupuk bisa larut',
            detailMessage:
                'Peluang hujan $rain% hari ini. Pupuk berisiko larut terbawa hujan — pertimbangkan menunda ke besok.',
            tone: CareWeatherAdviceTone.rain,
            suggestSnooze: true,
          );
        case CareActionTypes.pruning:
          return CareWeatherAdvice(
            badgeText: 'Lembap · Hindari pangkas basah',
            detailMessage:
                'Peluang hujan $rain% hari ini. Pemangkasan saat basah rentan infeksi jamur — pertimbangkan menunda ke besok.',
            tone: CareWeatherAdviceTone.rain,
            suggestSnooze: true,
          );
      }
    }

    final high = matched.high;
    if (high != null && high >= 32) {
      switch (task.actionType) {
        case CareActionTypes.watering:
          return CareWeatherAdvice(
            badgeText: 'Panas $high°C · Siram pagi/sore',
            detailMessage:
                'Suhu puncak $high°C hari ini. Siram pada pagi atau sore hari agar air tidak cepat menguap.',
            tone: CareWeatherAdviceTone.heat,
            suggestSnooze: false,
          );
        case CareActionTypes.repotting:
        case CareActionTypes.pruning:
          return CareWeatherAdvice(
            badgeText: 'Panas $high°C · Kerjakan teduh',
            detailMessage:
                'Suhu puncak $high°C hari ini. Lakukan perawatan di tempat teduh atau sore hari agar tanaman tidak stres panas.',
            tone: CareWeatherAdviceTone.heat,
            suggestSnooze: false,
          );
      }
    }
    return null;
  }

  bool isRainExpectedForTask(CareTask task) =>
      weatherAdviceForTask(task)?.tone == CareWeatherAdviceTone.rain;

  String plantNameFor(CareTask task) {
    if (task.plantName.isNotEmpty) return task.plantName;
    for (final plant in _plants) {
      if (plant.id == task.plantId) return plant.name;
    }
    return 'Tanaman #${task.plantId}';
  }

  String plantSpeciesFor(CareTask task) {
    if (task.plantSpecies.isNotEmpty) return task.plantSpecies;
    for (final plant in _plants) {
      if (plant.id == task.plantId) return plant.speciesName;
    }
    return '';
  }

  // Menggabungkan filter tanaman, tanggal, rentang waktu, jenis tindakan, dan kata kunci lalu mengurutkan jadwal.
  List<CareTask> _baseFilteredTasks() {
    final now = _now();
    final today = DateTime(now.year, now.month, now.day);
    if (_cachedBaseFiltered != null &&
        _cachedFilterDay != null &&
        isSameCareDay(_cachedFilterDay!, today)) {
      return _cachedBaseFiltered!;
    }

    final query = _searchQuery.trim().toLowerCase();

    final list = _tasks.where((task) {
      if (_selectedPlantId != null && task.plantId != _selectedPlantId) {
        return false;
      }
      if (_selectedDate != null && !isSameCareDay(task.dueDate, _selectedDate!)) {
        return false;
      }
      switch (_timeFilter) {
        case CareTimeFilter.all:
          break;
        case CareTimeFilter.today:
          if (!isSameCareDay(task.dueDate, today)) return false;
        case CareTimeFilter.upcoming:
          if (!task.dueDate.isAfter(today)) return false;
      }
      if (_actionFilter.isNotEmpty && task.actionType != _actionFilter) {
        return false;
      }
      if (query.isNotEmpty) {
        final hay =
            '${task.title} ${task.instructions} ${plantNameFor(task)} ${task.actionType}'
                .toLowerCase();
        if (!hay.contains(query)) return false;
      }
      return true;
    }).toList();

    list.sort((a, b) {
      final statusCmp = (a.isCompleted ? 1 : 0).compareTo(b.isCompleted ? 1 : 0);
      if (statusCmp != 0) return statusCmp;
      final dateCmp = a.dueDate.compareTo(b.dueDate);
      if (dateCmp != 0) return dateCmp;
      return a.id.compareTo(b.id);
    });
    _cachedBaseFiltered = list;
    _cachedFilterDay = today;
    return list;
  }

  List<CareTask> get filteredTasks {
    return _baseFilteredTasks().where((task) {
      switch (_statusFilter) {
        case CareStatusFilter.all:
          return true;
        case CareStatusFilter.pending:
          return task.isPending;
        case CareStatusFilter.completed:
          return task.isCompleted;
      }
    }).toList();
  }

  List<CareTask> get overdueTasks =>
      filteredTasks.where((t) => t.isPending && t.isOverdue).toList();

  List<CareTask> get todayTasks {
    final now = _now();
    final today = DateTime(now.year, now.month, now.day);
    return filteredTasks
        .where(
          (t) => t.isPending && !t.isOverdue && isSameCareDay(t.dueDate, today),
        )
        .toList();
  }

  List<CareTask> get upcomingTasks {
    final now = _now();
    final today = DateTime(now.year, now.month, now.day);
    return filteredTasks
        .where(
          (t) => t.isPending && !t.isOverdue && t.dueDate.isAfter(today),
        )
        .toList();
  }

  List<CareTask> get completedTasks =>
      filteredTasks.where((t) => t.isCompleted).toList();

  void _invalidateFilterCache() {
    _cachedBaseFiltered = null;
    _cachedFilterDay = null;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  // Memuat tugas, daftar tanaman, dan ruang tanam secara paralel; daftar ruang punya fallback aman jika gagal.
  Future<void> loadAll() async {
    _isLoading = true;
    _errorMessage = null;
    _notify();

    final loadVersion = ++_tasksVersion;

    try {
      final results = await Future.wait([
        _repository.listTasks(),
        _repository.listPlants(),
        _repository.listSpaces().catchError((_) => _spaces),
      ]);
      final loadedTasks = results[0] as List<CareTask>;
      final loadedPlants = results[1] as List<CarePlant>;
      final loadedSpaces = results[2] as List<CareSpace>;

      if (_disposed) return;
      _plants = loadedPlants;
      _spaces = loadedSpaces;
      if (_selectedPlantId != null &&
          !_plants.any((p) => p.id == _selectedPlantId)) {
        _selectedPlantId = null;
      }

      // Jangan timpa _tasks jika ada mutasi yang lebih baru selesai saat loadAll masih berjalan.
      final bool concurrentMutation = loadVersion != _tasksVersion;
      if (!concurrentMutation) {
        _tasks = loadedTasks;
        _syncWarningMessage = null;
      }
      _errorMessage = null;
      _invalidateFilterCache();
      _isLoading = false;
      _notify();

      if (concurrentMutation) {
        await _reconcileTasksWithServer();
      }
      await loadWeather();
    } on ApiException catch (e) {
      if (_disposed) return;
      _errorMessage = e.message;
      _isLoading = false;
      _notify();
    } catch (_) {
      if (_disposed) return;
      _errorMessage = 'Gagal memuat tugas perawatan. Periksa koneksi internet.';
      _isLoading = false;
      _notify();
    }
  }

  // Mengambil cuaca untuk tanaman target dengan guard generasi request agar respons usang tidak menimpa tanaman/ruang terbaru.
  Future<void> loadWeather() async {
    final requestId = ++_weatherRequestId;
    final target = weatherTargetPlant;
    if (target == null) {
      _weather = null;
      _weatherError = null;
      _weatherUnavailableOnServer = false;
      _isLoadingWeather = false;
      _notify();
      return;
    }

    _isLoadingWeather = true;
    _weatherError = null;
    _weatherUnavailableOnServer = false;
    _notify();

    try {
      final fetched = await _repository.getWeather(target.id);
      if (_disposed || requestId != _weatherRequestId) return;
      _weather = fetched;
      _weatherError = null;
    } on ApiException catch (e) {
      if (_disposed || requestId != _weatherRequestId) return;
      if (e.statusCode == 404) {
        _weatherUnavailableOnServer = true;
        _weatherError = null;
      } else {
        _weatherError = e.message;
      }
    } catch (_) {
      if (_disposed || requestId != _weatherRequestId) return;
      _weatherError = 'Prakiraan cuaca sementara tidak tersedia.';
    } finally {
      if (!_disposed && requestId == _weatherRequestId) {
        _isLoadingWeather = false;
        _notify();
      }
    }
  }

  Future<void> updateCareSpace(int plantId, int? growingSpaceId) async {
    await _repository.setCareSpace(
      plantId: plantId,
      growingSpaceId: growingSpaceId,
    );
    await loadWeather();
  }

  void setSearchQuery(String query) {
    final normalized = query.trim();
    if (_searchQuery == normalized) return;
    _searchQuery = normalized;
    _invalidateFilterCache();
    _notify();
  }

  void setStatusFilter(CareStatusFilter filter) {
    if (_statusFilter == filter) return;
    _statusFilter = filter;
    _notify();
  }

  void setTimeFilter(CareTimeFilter filter) {
    if (_timeFilter == filter) return;
    _timeFilter = filter;
    _invalidateFilterCache();
    _notify();
  }

  void setActionFilter(String actionType) {
    if (_actionFilter == actionType) return;
    _actionFilter = actionType;
    _invalidateFilterCache();
    _notify();
  }

  void toggleSelectedDate(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    if (_selectedDate != null && isSameCareDay(_selectedDate!, normalized)) {
      _selectedDate = null;
    } else {
      _selectedDate = normalized;
    }
    _invalidateFilterCache();
    _notify();
  }

  void clearSelectedDate() {
    if (_selectedDate == null) return;
    _selectedDate = null;
    _invalidateFilterCache();
    _notify();
  }

  Future<void> setSelectedPlant(int? plantId) async {
    if (_selectedPlantId == plantId) return;
    _selectedPlantId = plantId;
    _invalidateFilterCache();
    _notify();
    await loadWeather();
  }

  Future<void> resetFilters() async {
    final plantChanged = _selectedPlantId != null;
    _searchQuery = '';
    _timeFilter = CareTimeFilter.all;
    _actionFilter = '';
    _selectedPlantId = null;
    _selectedDate = null;
    _invalidateFilterCache();
    _notify();
    if (plantChanged) {
      await loadWeather();
    }
  }

  Future<CareTask> createTask(CareTaskDraft draft) async {
    final created = await _repository.createTask(draft);
    if (!_disposed) {
      _tasks = [
        ..._tasks.where((t) => t.id != created.id),
        created,
      ];
      _tasksVersion++;
      _invalidateFilterCache();
      _notify();
    }
    await _reconcileTasksWithServer();
    return created;
  }

  Future<CareTask> updateTask(int id, CareTaskDraft draft) async {
    _busyTaskIds.add(id);
    _notify();
    try {
      final updated = await _repository.updateTask(id, draft);
      if (!_disposed) {
        _tasks = _tasks.map((t) => t.id == id ? updated : t).toList();
        _tasksVersion++;
        _invalidateFilterCache();
        _notify();
      }
      await _reconcileTasksWithServer();
      return updated;
    } finally {
      _busyTaskIds.remove(id);
      _notify();
    }
  }

  // Menggeser tanggal tugas ke besok (atau +1 hari bila sudah di masa depan) via PATCH tanpa menghapus tugas.
  Future<CareTask> snoozeTaskToTomorrow(CareTask task) {
    final now = _now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    final nextDate = task.dueDate.isAfter(today)
        ? DateTime(task.dueDate.year, task.dueDate.month, task.dueDate.day + 1)
        : tomorrow;
    return restoreTaskDueDate(task, nextDate);
  }

  // Dipakai ulang oleh aksi `Urungkan` pada SnackBar untuk mengembalikan tanggal jadwal semula.
  Future<CareTask> restoreTaskDueDate(CareTask task, DateTime dueDate) {
    return updateTask(
      task.id,
      CareTaskDraft(
        plantId: task.plantId,
        title: task.title,
        actionType: task.actionType,
        dueDate: dueDate,
        repeatEvery: task.repeatEvery,
        instructions: task.instructions,
      ),
    );
  }

  Future<void> deleteTask(int id) async {
    _busyTaskIds.add(id);
    _notify();
    try {
      await _repository.deleteTask(id);
      if (!_disposed) {
        _tasks = _tasks.where((t) => t.id != id).toList();
        _tasksVersion++;
        _invalidateFilterCache();
        _notify();
      }
      await _reconcileTasksWithServer();
    } finally {
      _busyTaskIds.remove(id);
      _notify();
    }
  }

  Future<CompleteTaskResult> completeTask(int id) async {
    _busyTaskIds.add(id);
    _notify();
    try {
      final result = await _repository.completeTask(id);
      if (!_disposed) {
        _tasks = _tasks.map((t) => t.id == id ? result.task : t).toList();
        _tasksVersion++;
        _invalidateFilterCache();
        _notify();
      }
      await _reconcileTasksWithServer();
      return result;
    } finally {
      _busyTaskIds.remove(id);
      _notify();
    }
  }

  Future<UndoTaskResult> undoTask(int id) async {
    _busyTaskIds.add(id);
    _notify();
    try {
      final result = await _repository.undoTask(id);
      if (!_disposed) {
        _tasks = _tasks.map((t) => t.id == id ? result.task : t).toList();
        _tasksVersion++;
        _invalidateFilterCache();
        _notify();
      }
      await _reconcileTasksWithServer();
      return result;
    } finally {
      _busyTaskIds.remove(id);
      _notify();
    }
  }

  // Menserialisasi & memversi ulang sinkronisasi server agar GET lama tidak menimpa mutasi yang lebih baru,
  // serta melakukan retry 1x dan menampilkan peringatan bila rekonsiliasi tugas berulang tetap gagal.
  Future<void> _reconcileTasksWithServer() async {
    if (_activeTaskSync != null) {
      _needsAnotherSync = true;
      return _activeTaskSync;
    }
    final syncFuture = _runTaskSyncLoop();
    _activeTaskSync = syncFuture;
    try {
      await syncFuture;
    } finally {
      if (identical(_activeTaskSync, syncFuture)) {
        _activeTaskSync = null;
      }
    }
  }

  Future<void> _runTaskSyncLoop() async {
    do {
      _needsAnotherSync = false;
      final startVersion = _tasksVersion;
      var synced = false;
      for (var attempt = 0; attempt < 2; attempt++) {
        try {
          final fresh = await _repository.listTasks();
          if (_disposed) return;
          if (_tasksVersion != startVersion) {
            // Mutasi baru terjadi selama GET: buang snapshot usang dan sinkron ulang.
            _needsAnotherSync = true;
            synced = true;
            break;
          }
          _tasks = fresh;
          _syncWarningMessage = null;
          _errorMessage = null;
          _invalidateFilterCache();
          _notify();
          synced = true;
          break;
        } catch (_) {
          if (_disposed) return;
          if (_tasksVersion != startVersion) {
            _needsAnotherSync = true;
            synced = true;
            break;
          }
        }
      }
      if (!synced && !_disposed) {
        _syncWarningMessage =
            'Perubahan tersimpan, tetapi sinkronisasi jadwal gagal. Ketuk Muat ulang.';
        _notify();
      }
    } while (_needsAnotherSync && !_disposed);
  }
}
