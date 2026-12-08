/// Valid care task action choices matching Django `CareTask.ACTIONS`.
class CareActionTypes {
  CareActionTypes._();

  static const String watering = 'Watering';
  static const String fertilizing = 'Fertilizing';
  static const String pruning = 'Pruning';
  static const String inspection = 'Inspection';
  static const String repotting = 'Repotting';

  static const List<String> all = [
    watering,
    fertilizing,
    pruning,
    inspection,
    repotting,
  ];

  static const Map<String, String> labels = {
    watering: 'Watering',
    fertilizing: 'Fertilizing',
    pruning: 'Pruning',
    inspection: 'Inspection',
    repotting: 'Repotting',
  };

  static const Map<String, String> shortDescriptions = {
    watering: 'Soil & water',
    fertilizing: 'Nutrients',
    pruning: 'Pinch, trim',
    inspection: 'Pests, spots',
    repotting: 'Pot & soil',
  };

  /// Default titles matching `plant_care/forms.py` (`TITLES`).
  static const Map<String, String> defaultTitles = {
    watering: 'Check soil moisture',
    fertilizing: 'Feed with diluted fertilizer',
    pruning: 'Trim yellow leaves',
    inspection: 'Check leaf condition',
    repotting: 'Move to a larger pot',
  };

  static String labelOf(String actionType) => labels[actionType] ?? actionType;

  static String descriptionOf(String actionType) =>
      shortDescriptions[actionType] ?? '';

  static String defaultTitleOf(String actionType) =>
      defaultTitles[actionType] ?? '';
}

class CareTask {
  final int id;
  final int plantId;
  final String plantName;
  final String plantSpecies;
  final String plantStatus;
  final String title;
  final String actionType;
  final DateTime dueDate;
  final int? repeatEvery;
  final String repeatLabel;
  final String instructions;
  final String status;
  final DateTime? completedAt;
  final bool overdue;

  const CareTask({
    required this.id,
    required this.plantId,
    required this.plantName,
    required this.plantSpecies,
    required this.plantStatus,
    required this.title,
    required this.actionType,
    required this.dueDate,
    required this.repeatEvery,
    required this.repeatLabel,
    required this.instructions,
    required this.status,
    required this.completedAt,
    required this.overdue,
  });

  bool get isCompleted => status == 'Completed';
  bool get isPending => !isCompleted;
  bool get isOverdue => overdue;
  bool get isPlantActive => plantStatus != 'finished';
}

class CareTaskDraft {
  final int plantId;
  final String title;
  final String actionType;
  final DateTime dueDate;
  final int? repeatEvery;
  final String instructions;

  const CareTaskDraft({
    required this.plantId,
    required this.title,
    required this.actionType,
    required this.dueDate,
    required this.repeatEvery,
    required this.instructions,
  });
}

class CompleteTaskResult {
  final bool completed;
  final int? nextId;
  final CareTask task;

  const CompleteTaskResult({
    required this.completed,
    required this.nextId,
    required this.task,
  });
}

class UndoTaskResult {
  final bool undone;
  final CareTask task;

  const UndoTaskResult({
    required this.undone,
    required this.task,
  });
}
