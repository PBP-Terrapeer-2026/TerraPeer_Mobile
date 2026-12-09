import 'journal_entry.dart';

class JournalWeatherSnapshot {
  final num? temperatureCelsius;
  final JournalWeatherCondition condition;
  final String summaryText;
  final String? spaceName;
  final bool isLive;

  const JournalWeatherSnapshot({
    this.temperatureCelsius,
    required this.condition,
    required this.summaryText,
    this.spaceName,
    this.isLive = false,
  });
}
