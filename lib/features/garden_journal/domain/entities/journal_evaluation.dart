import 'journal_entry.dart';

class JournalWeekActivity {
  final String label;
  final int count;
  final int barPercent;

  const JournalWeekActivity({
    required this.label,
    required this.count,
    required this.barPercent,
  });
}

class JournalPlantSummary {
  final String plantName;
  final int entryCount;
  final int harvestCount;
  final int issueCount;

  const JournalPlantSummary({
    required this.plantName,
    required this.entryCount,
    required this.harvestCount,
    required this.issueCount,
  });
}

class JournalEvaluation {
  final String month;
  final String monthLabel;
  final int totalEntries;
  final int harvestCount;
  final int problemCount;
  final int growthCount;
  final int floweringCount;
  final int plantCount;
  final List<JournalWeekActivity> weeklyActivity;
  final List<JournalPlantSummary> plantSummary;
  final List<String> whatWentWell;
  final List<String> nextMonthSuggestions;

  const JournalEvaluation({
    required this.month,
    required this.monthLabel,
    required this.totalEntries,
    required this.harvestCount,
    required this.problemCount,
    required this.growthCount,
    required this.floweringCount,
    required this.plantCount,
    required this.weeklyActivity,
    required this.plantSummary,
    required this.whatWentWell,
    required this.nextMonthSuggestions,
  });

  factory JournalEvaluation.fromEntries(
    List<JournalEntry> allEntries,
    DateTime monthStart,
  ) {
    final monthEntries = allEntries
        .where(
          (e) =>
              e.entryDate.year == monthStart.year &&
              e.entryDate.month == monthStart.month,
        )
        .toList();

    final total = monthEntries.length;
    final harvests = monthEntries
        .where((e) => e.entryType == JournalEntryType.harvest)
        .length;
    final problems = monthEntries
        .where((e) => e.entryType == JournalEntryType.issue)
        .length;
    final growth = monthEntries
        .where((e) => e.entryType == JournalEntryType.growth)
        .length;
    final flowering = monthEntries
        .where((e) => e.entryType == JournalEntryType.flowering)
        .length;

    final byPlant = <String, _PlantAccumulator>{};
    for (final entry in monthEntries) {
      final acc = byPlant.putIfAbsent(entry.plantName, _PlantAccumulator.new);
      acc.total += 1;
      if (entry.entryType == JournalEntryType.harvest) acc.harvests += 1;
      if (entry.entryType == JournalEntryType.issue) acc.issues += 1;
    }

    final plantSummary =
        byPlant.entries
            .map(
              (e) => JournalPlantSummary(
                plantName: e.key,
                entryCount: e.value.total,
                harvestCount: e.value.harvests,
                issueCount: e.value.issues,
              ),
            )
            .toList()
          ..sort((a, b) => a.plantName.compareTo(b.plantName));

    final firstDay = DateTime(monthStart.year, monthStart.month, 1);
    final daysInMonth = DateTime(monthStart.year, monthStart.month + 1, 0).day;
    final firstWeekday = firstDay.weekday - 1; // 0 = Monday
    final weekCount = (firstWeekday + daysInMonth + 6) ~/ 7;
    final counts = List<int>.filled(weekCount, 0);
    for (final entry in monthEntries) {
      final index = (entry.entryDate.day - 1 + firstWeekday) ~/ 7;
      if (index >= 0 && index < weekCount) counts[index] += 1;
    }
    final maxCount = counts.fold<int>(0, (m, c) => c > m ? c : m);
    final weeklyActivity = [
      for (var i = 0; i < weekCount; i++)
        JournalWeekActivity(
          label: 'Week ${i + 1}',
          count: counts[i],
          barPercent: maxCount == 0
              ? 0
              : ((counts[i] / maxCount) * 100).round(),
        ),
    ];

    final well = <String>[
      if (total > 0) 'You recorded $total journal entries this month.',
      if (growth > 0 || flowering > 0)
        'You recorded $growth growth and $flowering flowering entries.',
      if (harvests > 0) 'You recorded $harvests harvest entries.',
      if (total == 0)
        'No journal activity has been recorded for this month yet.',
    ];

    final suggestions = <String>[
      if (problems > 0)
        'Review the $problems problem entries and record any changes in plant condition.',
      if (harvests > 0) 'Continue recording harvest quantities and units to compare future harvests.',
      if (problems == 0 && harvests == 0) 'Record growth, flowering, harvests, or problems you observe during the next month.',
    ];

    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    final mStr = monthStart.month.toString().padLeft(2, '0');
    return JournalEvaluation(
      month: '${monthStart.year}-$mStr',
      monthLabel: '${months[monthStart.month - 1]} ${monthStart.year}',
      totalEntries: total,
      harvestCount: harvests,
      problemCount: problems,
      growthCount: growth,
      floweringCount: flowering,
      plantCount: byPlant.length,
      weeklyActivity: weeklyActivity,
      plantSummary: plantSummary,
      whatWentWell: well,
      nextMonthSuggestions: suggestions,
    );
  }
}

class _PlantAccumulator {
  int total = 0;
  int harvests = 0;
  int issues = 0;
}
