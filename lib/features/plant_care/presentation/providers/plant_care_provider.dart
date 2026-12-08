import 'package:flutter/foundation.dart';

import '../../../../core/network/api_exception.dart';
import '../../domain/entities/care_plant.dart';
import '../../domain/entities/care_task.dart';
import '../../domain/entities/care_weather.dart';
import '../../domain/repositories/care_task_repository.dart';
import '../widgets/care_formatters.dart';

enum CareStatusFilter { all, pending, completed }

enum CareTimeFilter { all, today, upcoming }

class PlantCareProvider extends ChangeNotifier {
  final CareTaskRepository _repository;

  PlantCareProvider(this._repository, {int? initialPlantId})
      : _selectedPlantId = initialPlantId;

  bool _disposed = false;
  List<CareTask> _tasks = const [];
  List<CarePlant> _plants = const [];
  List<CareSpace> _spaces = const [];
  List<CareTask>? _cachedBaseFiltered;

  bool _isLoading = false;
  String? _errorMessage;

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

  bool isRainExpectedForTask(CareTask task) {
    if (!task.isPending ||
        task.actionType != CareActionTypes.watering ||
        _weather == null ||
        !_weather!.hasLocation ||
        _weather!.plantId != task.plantId) {
      return false;
    }
    for (final day in _weather!.days) {
      if (isSameCareDay(day.date, task.dueDate) && (day.rain ?? 0) >= 50) {
        return true;
      }
    }
    return false;
  }

  String plantNameFor(CareTask task) {
    if (task.plantName.isNotEmpty) return task.plantName;
    for (final plant in _plants) {
      if (plant.id == task.plantId) return plant.name;
    }
    return 'Plant #${task.plantId}';
  }

  String plantSpeciesFor(CareTask task) {
    if (task.plantSpecies.isNotEmpty) return task.plantSpecies;
    for (final plant in _plants) {
      if (plant.id == task.plantId) return plant.speciesName;
    }
    return '';
  }

  List<CareTask> _baseFilteredTasks() {
    if (_cachedBaseFiltered != null) return _cachedBaseFiltered!;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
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
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return filteredTasks
        .where(
          (t) => t.isPending && !t.isOverdue && isSameCareDay(t.dueDate, today),
        )
        .toList();
  }

  List<CareTask> get upcomingTasks {
    final now = DateTime.now();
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
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> loadAll() async {
    _isLoading = true;
    _errorMessage = null;
    _notify();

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
      _tasks = loadedTasks;
      _plants = loadedPlants;
      _spaces = loadedSpaces;
      if (_selectedPlantId != null &&
          !_plants.any((p) => p.id == _selectedPlantId)) {
        _selectedPlantId = null;
      }
      _invalidateFilterCache();
      _isLoading = false;
      _notify();

      await loadWeather();
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      _notify();
    } catch (_) {
      _errorMessage = 'Failed to load care tasks. Please check your connection.';
      _isLoading = false;
      _notify();
    }
  }

  Future<void> loadWeather() async {
    final target = weatherTargetPlant;
    if (target == null) {
      _weather = null;
      _weatherError = null;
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
      if (_disposed) return;
      _weather = fetched;
      _weatherError = null;
    } on ApiException catch (e) {
      if (_disposed) return;
      if (e.statusCode == 404) {
        _weatherUnavailableOnServer = true;
        _weatherError = null;
      } else {
        _weatherError = e.message;
      }
    } catch (_) {
      if (_disposed) return;
      _weatherError = 'Weather forecast is temporarily unavailable.';
    } finally {
      _isLoadingWeather = false;
      _notify();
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
    await _refreshTasksQuietly(fallbackAdd: created);
    return created;
  }

  Future<CareTask> updateTask(int id, CareTaskDraft draft) async {
    _busyTaskIds.add(id);
    _notify();
    try {
      final updated = await _repository.updateTask(id, draft);
      await _refreshTasksQuietly(fallbackReplace: updated);
      return updated;
    } finally {
      _busyTaskIds.remove(id);
      _notify();
    }
  }

  Future<CareTask> snoozeTaskToTomorrow(CareTask task) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final nextDate = task.dueDate.isAfter(today)
        ? task.dueDate.add(const Duration(days: 1))
        : tomorrow;
    return restoreTaskDueDate(task, nextDate);
  }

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
      _tasks = _tasks.where((t) => t.id != id).toList();
      _invalidateFilterCache();
      _notify();
      await _refreshTasksQuietly();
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
      await _refreshTasksQuietly(fallbackReplace: result.task);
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
      await _refreshTasksQuietly(fallbackReplace: result.task);
      return result;
    } finally {
      _busyTaskIds.remove(id);
      _notify();
    }
  }

  Future<void> _refreshTasksQuietly({
    CareTask? fallbackAdd,
    CareTask? fallbackReplace,
  }) async {
    try {
      final fresh = await _repository.listTasks();
      if (_disposed) return;
      _tasks = fresh;
      _invalidateFilterCache();
      _notify();
    } catch (_) {
      if (_disposed) return;
      if (fallbackAdd != null) {
        _tasks = [..._tasks, fallbackAdd];
      } else if (fallbackReplace != null) {
        _tasks = _tasks
            .map((t) => t.id == fallbackReplace.id ? fallbackReplace : t)
            .toList();
      }
      _invalidateFilterCache();
      _notify();
    }
  }
}
