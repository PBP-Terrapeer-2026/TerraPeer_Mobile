import '../../domain/entities/care_plant.dart';
import '../../domain/entities/care_task.dart';
import '../../domain/entities/care_weather.dart';
import '../../domain/repositories/care_task_repository.dart';
import '../datasources/care_task_remote_data_source.dart';

class CareTaskRepositoryImpl implements CareTaskRepository {
  final CareTaskRemoteDataSource _remote;

  const CareTaskRepositoryImpl(this._remote);

  @override
  Future<List<CareTask>> listTasks() => _remote.listTasks();

  @override
  Future<List<CarePlant>> listPlants() => _remote.listPlants();

  @override
  Future<List<CareSpace>> listSpaces() => _remote.listSpaces();

  @override
  Future<CareTask> createTask(CareTaskDraft draft) => _remote.createTask(draft);

  @override
  Future<CareTask> updateTask(int id, CareTaskDraft draft) =>
      _remote.updateTask(id, draft);

  @override
  Future<void> deleteTask(int id) => _remote.deleteTask(id);

  @override
  Future<CompleteTaskResult> completeTask(int id) => _remote.completeTask(id);

  @override
  Future<UndoTaskResult> undoTask(int id) => _remote.undoTask(id);

  @override
  Future<CareWeather> getWeather(int plantId) => _remote.getWeather(plantId);

  @override
  Future<CareSpace?> setCareSpace({
    required int plantId,
    required int? growingSpaceId,
  }) =>
      _remote.setCareSpace(plantId: plantId, growingSpaceId: growingSpaceId);
}
