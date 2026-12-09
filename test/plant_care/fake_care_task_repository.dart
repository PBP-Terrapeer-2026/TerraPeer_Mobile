import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terrapeer_mobile/core/network/api_exception.dart';
import 'package:terrapeer_mobile/core/theme/app_theme.dart';
import 'package:terrapeer_mobile/features/plant_care/domain/entities/care_plant.dart';
import 'package:terrapeer_mobile/features/plant_care/domain/entities/care_task.dart';
import 'package:terrapeer_mobile/features/plant_care/domain/entities/care_weather.dart';
import 'package:terrapeer_mobile/features/plant_care/domain/repositories/care_task_repository.dart';
import 'package:terrapeer_mobile/features/plant_care/presentation/pages/plant_care_page.dart';

class FakeCareTaskRepository implements CareTaskRepository {
  List<CareTask> tasks;
  List<CarePlant> plants;
  List<CareSpace> spaces;
  CareWeather? weatherResponse;
  bool failList = false;
  bool failUndoWithConflict = false;
  int listCalls = 0;
  int? lastAssignedSpaceId;
  int? lastAssignedPlantId;
  final Map<int, int> _generatedFollowUp = {};
  int _nextId = 100;

  FakeCareTaskRepository({
    List<CareTask>? tasks,
    List<CarePlant>? plants,
    List<CareSpace>? spaces,
    this.weatherResponse,
  })  : tasks = tasks ?? [],
        plants = plants ?? [],
        spaces = spaces ?? [];

  @override
  Future<List<CareTask>> listTasks() async {
    listCalls++;
    if (failList) {
      throw const ApiException(statusCode: 500, message: 'Server error.');
    }
    return List<CareTask>.from(tasks);
  }

  @override
  Future<List<CarePlant>> listPlants() async => List<CarePlant>.from(plants);

  @override
  Future<List<CareSpace>> listSpaces() async => List<CareSpace>.from(spaces);

  @override
  Future<CareTask> createTask(CareTaskDraft draft) async {
    final plant = plants.firstWhere((p) => p.id == draft.plantId);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final created = CareTask(
      id: _nextId++,
      plantId: draft.plantId,
      plantName: plant.name,
      plantSpecies: plant.speciesName,
      plantStatus: plant.status,
      title: draft.title,
      actionType: draft.actionType,
      dueDate: draft.dueDate,
      repeatEvery: draft.repeatEvery,
      repeatLabel: _repeatLabelFor(draft.repeatEvery),
      instructions: draft.instructions,
      status: 'Pending',
      completedAt: null,
      overdue: draft.dueDate.isBefore(today),
    );
    tasks.add(created);
    return created;
  }

  @override
  Future<CareTask> updateTask(int id, CareTaskDraft draft) async {
    final index = tasks.indexWhere((t) => t.id == id);
    final old = tasks[index];
    final plant = plants.firstWhere((p) => p.id == draft.plantId);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final updated = CareTask(
      id: old.id,
      plantId: draft.plantId,
      plantName: plant.name,
      plantSpecies: plant.speciesName,
      plantStatus: plant.status,
      title: draft.title,
      actionType: draft.actionType,
      dueDate: draft.dueDate,
      repeatEvery: draft.repeatEvery,
      repeatLabel: _repeatLabelFor(draft.repeatEvery),
      instructions: draft.instructions,
      status: old.status,
      completedAt: old.completedAt,
      overdue: old.isPending && draft.dueDate.isBefore(today),
    );
    tasks[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteTask(int id) async {
    tasks.removeWhere((t) => t.id == id);
  }

  @override
  Future<CompleteTaskResult> completeTask(int id) async {
    final index = tasks.indexWhere((t) => t.id == id);
    final old = tasks[index];
    final done = CareTask(
      id: old.id,
      plantId: old.plantId,
      plantName: old.plantName,
      plantSpecies: old.plantSpecies,
      plantStatus: old.plantStatus,
      title: old.title,
      actionType: old.actionType,
      dueDate: old.dueDate,
      repeatEvery: old.repeatEvery,
      repeatLabel: old.repeatLabel,
      instructions: old.instructions,
      status: 'Completed',
      completedAt: DateTime(2026, 12, 8, 10, 0),
      overdue: false,
    );
    tasks[index] = done;

    int? nextId;
    if (old.repeatEvery != null && old.isPlantActive) {
      nextId = _nextId++;
      _generatedFollowUp[id] = nextId;
      tasks.add(
        CareTask(
          id: nextId,
          plantId: old.plantId,
          plantName: old.plantName,
          plantSpecies: old.plantSpecies,
          plantStatus: old.plantStatus,
          title: old.title,
          actionType: old.actionType,
          dueDate: old.dueDate.add(Duration(days: old.repeatEvery!)),
          repeatEvery: old.repeatEvery,
          repeatLabel: old.repeatLabel,
          instructions: old.instructions,
          status: 'Pending',
          completedAt: null,
          overdue: false,
        ),
      );
    }
    return CompleteTaskResult(completed: true, nextId: nextId, task: done);
  }

  @override
  Future<UndoTaskResult> undoTask(int id) async {
    if (failUndoWithConflict) {
      throw const ApiException(
        statusCode: 409,
        message:
            'Cannot undo: the next reminder has been changed or completed.',
      );
    }
    final index = tasks.indexWhere((t) => t.id == id);
    final old = tasks[index];
    final pending = CareTask(
      id: old.id,
      plantId: old.plantId,
      plantName: old.plantName,
      plantSpecies: old.plantSpecies,
      plantStatus: old.plantStatus,
      title: old.title,
      actionType: old.actionType,
      dueDate: old.dueDate,
      repeatEvery: old.repeatEvery,
      repeatLabel: old.repeatLabel,
      instructions: old.instructions,
      status: 'Pending',
      completedAt: null,
      overdue: false,
    );
    tasks[index] = pending;
    final followUpId = _generatedFollowUp.remove(id);
    if (followUpId != null) {
      tasks.removeWhere((t) => t.id == followUpId);
    }
    return UndoTaskResult(undone: true, task: pending);
  }

  @override
  Future<CareWeather> getWeather(int plantId) async {
    if (weatherResponse != null) return weatherResponse!;
    return CareWeather(
      plantId: plantId,
      plantName: 'Cherry Tomato',
      space: null,
      state: 'no-location',
      demo: false,
      days: const [],
    );
  }

  @override
  Future<CareSpace?> setCareSpace({
    required int plantId,
    required int? growingSpaceId,
  }) async {
    lastAssignedPlantId = plantId;
    lastAssignedSpaceId = growingSpaceId;
    if (growingSpaceId == null) {
      weatherResponse = CareWeather(
        plantId: plantId,
        plantName: 'Cherry Tomato',
        space: null,
        state: 'no-location',
        demo: false,
        days: const [],
      );
      return null;
    }
    final space = spaces.firstWhere((s) => s.id == growingSpaceId);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    weatherResponse = CareWeather(
      plantId: plantId,
      plantName: 'Cherry Tomato',
      space: space,
      state: 'ready',
      demo: false,
      days: [
        CareWeatherDay(
          date: today,
          low: 24,
          high: 31,
          rain: 30,
          mm: 0.8,
          label: 'Partly cloudy',
          style: 'mixed',
          icon: 'cloudsun',
        ),
      ],
    );
    return space;
  }

  static String _repeatLabelFor(int? repeatEvery) {
    if (repeatEvery == null) return 'Does not repeat';
    if (repeatEvery == 1) return 'Every day';
    return 'Every $repeatEvery days';
  }
}

Future<void> scrollCareTo(
  WidgetTester tester,
  Finder finder, {
  double delta = 200,
}) async {
  await tester.scrollUntilVisible(
    finder,
    delta,
    scrollable: find.byType(Scrollable).first,
  );
}

Future<void> pumpPlantCarePage(
  WidgetTester tester,
  CareTaskRepository repository, {
  int? initialPlantId,
  Size size = const Size(430, 932),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(useGoogleFonts: false),
      home: Scaffold(
        appBar: AppBar(title: const Text('Plant Care')),
        body: PlantCarePage(
          repository: repository,
          initialPlantId: initialPlantId,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
