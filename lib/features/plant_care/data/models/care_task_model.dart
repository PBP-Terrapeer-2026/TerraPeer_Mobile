import '../../domain/entities/care_task.dart';

class CareTaskModel extends CareTask {
  const CareTaskModel({
    required super.id,
    required super.plantId,
    required super.plantName,
    required super.plantSpecies,
    required super.plantStatus,
    required super.title,
    required super.actionType,
    required super.dueDate,
    required super.repeatEvery,
    required super.repeatLabel,
    required super.instructions,
    required super.status,
    required super.completedAt,
    required super.overdue,
  });

  factory CareTaskModel.fromJson(Map<String, dynamic> json) {
    final dueDate = _parseDate(json['due_date'] as String?);
    final status = (json['status'] as String?) ?? 'Pending';
    final repeatEvery = (json['repeat_every'] as num?)?.toInt();

    final overdueField = json['overdue'];
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final bool overdue = overdueField is bool
        ? overdueField
        : (status == 'Pending' && dueDate.isBefore(todayDate));

    final repeatLabelField = json['repeat_label'] as String?;
    final String repeatLabel = (repeatLabelField != null &&
            repeatLabelField.isNotEmpty)
        ? repeatLabelField
        : _fallbackRepeatLabel(repeatEvery);

    final completedRaw = json['completed_at'] as String?;

    return CareTaskModel(
      id: (json['id'] as num).toInt(),
      plantId: (json['plant'] as num).toInt(),
      plantName: (json['plant_name'] as String?) ?? '',
      plantSpecies: (json['plant_species'] as String?) ?? '',
      plantStatus: (json['plant_status'] as String?) ?? 'active',
      title: (json['title'] as String?) ?? '',
      actionType: (json['action_type'] as String?) ?? CareActionTypes.watering,
      dueDate: dueDate,
      repeatEvery: repeatEvery,
      repeatLabel: repeatLabel,
      instructions: (json['instructions'] as String?) ?? '',
      status: status,
      completedAt:
          completedRaw != null ? DateTime.tryParse(completedRaw) : null,
      overdue: overdue,
    );
  }

  static Map<String, dynamic> toPayloadJson(CareTaskDraft draft) {
    return {
      'plant': draft.plantId,
      'title': draft.title.trim(),
      'action_type': draft.actionType,
      'due_date': formatIsoDate(draft.dueDate),
      'repeat_every': draft.repeatEvery,
      'instructions': draft.instructions.trim(),
    };
  }

  static String formatIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static DateTime _parseDate(String? raw) {
    if (raw != null && raw.isNotEmpty) {
      final parsed = DateTime.tryParse(raw);
      if (parsed != null) {
        return DateTime(parsed.year, parsed.month, parsed.day);
      }
    }
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  static String _fallbackRepeatLabel(int? repeatEvery) {
    if (repeatEvery == null) return 'Does not repeat';
    if (repeatEvery == 1) return 'Every day';
    return 'Every $repeatEvery days';
  }
}

class CompleteTaskResultModel extends CompleteTaskResult {
  const CompleteTaskResultModel({
    required super.completed,
    required super.nextId,
    required super.task,
  });

  factory CompleteTaskResultModel.fromJson(Map<String, dynamic> json) {
    return CompleteTaskResultModel(
      completed: (json['completed'] as bool?) ?? false,
      nextId: (json['next_id'] as num?)?.toInt(),
      task: CareTaskModel.fromJson(
        Map<String, dynamic>.from(json['task'] as Map),
      ),
    );
  }
}

class UndoTaskResultModel extends UndoTaskResult {
  const UndoTaskResultModel({
    required super.undone,
    required super.task,
  });

  factory UndoTaskResultModel.fromJson(Map<String, dynamic> json) {
    return UndoTaskResultModel(
      undone: (json['undone'] as bool?) ?? false,
      task: CareTaskModel.fromJson(
        Map<String, dynamic>.from(json['task'] as Map),
      ),
    );
  }
}
