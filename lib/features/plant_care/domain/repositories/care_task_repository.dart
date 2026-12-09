import '../entities/care_plant.dart';
import '../entities/care_task.dart';
import '../entities/care_weather.dart';

abstract class CareTaskRepository {
  Future<List<CareTask>> listTasks();
  Future<List<CarePlant>> listPlants();
  Future<List<CareSpace>> listSpaces();
  Future<CareTask> createTask(CareTaskDraft draft);
  Future<CareTask> updateTask(int id, CareTaskDraft draft);
  Future<void> deleteTask(int id);
  Future<CompleteTaskResult> completeTask(int id);
  Future<UndoTaskResult> undoTask(int id);
  Future<CareWeather> getWeather(int plantId);
  Future<CareSpace?> setCareSpace({
    required int plantId,
    required int? growingSpaceId,
  });
}
