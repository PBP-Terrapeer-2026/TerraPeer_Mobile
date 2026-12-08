import '../../domain/entities/journal_evaluation.dart';

class JournalEvaluationModel {
  const JournalEvaluationModel._();

  static JournalEvaluation fromJson(Map<String, dynamic> json) {
    final weeklyRaw = json['weekly_activity'];
    final weekly = weeklyRaw is List
        ? weeklyRaw
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .map(
                (item) => JournalWeekActivity(
                  label: (item['label'] as String?) ?? '',
                  count: (item['count'] as num?)?.toInt() ?? 0,
                  barPercent: (item['bar_height'] as num?)?.toInt() ?? 0,
                ),
              )
              .toList()
        : const <JournalWeekActivity>[];

    final plantRaw = json['plant_summary'];
    final plantSummary = plantRaw is List
        ? plantRaw
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .map(
                (item) => JournalPlantSummary(
                  plantName: (item['plant_name'] as String?) ?? '',
                  entryCount: (item['entry_count'] as num?)?.toInt() ?? 0,
                  harvestCount: (item['harvest_count'] as num?)?.toInt() ?? 0,
                  issueCount: (item['issue_count'] as num?)?.toInt() ?? 0,
                ),
              )
              .toList()
        : const <JournalPlantSummary>[];

    return JournalEvaluation(
      month: (json['month'] as String?) ?? '',
      monthLabel: (json['month_label'] as String?) ?? '',
      totalEntries: (json['total_entries'] as num?)?.toInt() ?? 0,
      harvestCount: (json['harvest_count'] as num?)?.toInt() ?? 0,
      problemCount: (json['problem_count'] as num?)?.toInt() ?? 0,
      growthCount: (json['growth_count'] as num?)?.toInt() ?? 0,
      floweringCount: (json['flowering_count'] as num?)?.toInt() ?? 0,
      plantCount: (json['plant_count'] as num?)?.toInt() ?? 0,
      weeklyActivity: weekly,
      plantSummary: plantSummary,
      whatWentWell: _stringList(json['what_went_well']),
      nextMonthSuggestions: _stringList(json['next_month_suggestions']),
    );
  }

  static List<String> _stringList(dynamic raw) {
    if (raw is! List) return const [];
    return raw.map((e) => e.toString()).toList();
  }
}
