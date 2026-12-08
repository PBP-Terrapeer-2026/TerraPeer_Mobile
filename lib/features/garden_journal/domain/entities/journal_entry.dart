enum JournalEntryType {
  growth('growth', 'Growth'),
  flowering('flowering', 'Flowering'),
  harvest('harvest', 'Harvest'),
  issue('issue', 'Pest / Disease'),
  general('general', 'Other');

  final String apiValue;
  final String label;

  const JournalEntryType(this.apiValue, this.label);

  static JournalEntryType fromApi(String? value) {
    for (final item in values) {
      if (item.apiValue == value) return item;
    }
    return JournalEntryType.growth;
  }
}

enum JournalPlantCondition {
  normal('normal', 'Growing normally'),
  wilting('wilting', 'Wilting'),
  yellowLeaves('yellow_leaves', 'Yellow leaves'),
  pests('pests', 'Pests');

  final String apiValue;
  final String label;

  const JournalPlantCondition(this.apiValue, this.label);

  static JournalPlantCondition? fromApi(String? value) {
    if (value == null || value.isEmpty) return null;
    for (final item in values) {
      if (item.apiValue == value) return item;
    }
    return null;
  }
}

enum JournalWeatherCondition {
  sunny('sunny', 'Sunny'),
  partlyCloudy('partly_cloudy', 'Partly Cloudy'),
  cloudy('cloudy', 'Cloudy'),
  lightRain('light_rain', 'Light Rain'),
  heavyRain('heavy_rain', 'Heavy Rain'),
  stormy('stormy', 'Stormy'),
  foggy('foggy', 'Foggy'),
  windy('windy', 'Windy'),
  hot('hot', 'Hot'),
  other('other', 'Other');

  final String apiValue;
  final String label;

  const JournalWeatherCondition(this.apiValue, this.label);

  static JournalWeatherCondition? fromApi(String? value) {
    if (value == null || value.isEmpty) return null;
    for (final item in values) {
      if (item.apiValue == value) return item;
    }
    return null;
  }
}

class JournalEntry {
  final int id;
  final int? plantId;
  final String plantName;
  final String plantSpecies;
  final String plantStage;
  final DateTime entryDate;
  final JournalEntryType entryType;
  final String title;
  final String notes;
  final JournalPlantCondition? condition;
  final double? harvestQuantity;
  final String harvestUnit;
  final JournalWeatherCondition? weatherCondition;
  final String weatherSummary;
  final DateTime createdAt;
  final DateTime updatedAt;

  const JournalEntry({
    required this.id,
    required this.plantId,
    required this.plantName,
    this.plantSpecies = '',
    this.plantStage = '',
    required this.entryDate,
    required this.entryType,
    required this.title,
    required this.notes,
    this.condition,
    this.harvestQuantity,
    this.harvestUnit = '',
    this.weatherCondition,
    this.weatherSummary = '',
    required this.createdAt,
    required this.updatedAt,
  });

  String get displayWeather {
    if (weatherSummary.trim().isNotEmpty) return weatherSummary.trim();
    if (weatherCondition != null) return weatherCondition!.label;
    return '';
  }

  String get formattedHarvest {
    if (harvestQuantity == null) return '';
    final qty = harvestQuantity! % 1 == 0
        ? harvestQuantity!.toInt().toString()
        : harvestQuantity!
              .toStringAsFixed(2)
              .replaceFirst(RegExp(r'\.?0+$'), '');
    return harvestUnit.trim().isEmpty ? qty : '$qty ${harvestUnit.trim()}';
  }
}

class JournalEntryDraft {
  final int plantId;
  final DateTime entryDate;
  final JournalEntryType entryType;
  final String title;
  final String notes;
  final JournalPlantCondition? condition;
  final double? harvestQuantity;
  final String harvestUnit;
  final JournalWeatherCondition? weatherCondition;
  final String weatherSummary;

  const JournalEntryDraft({
    required this.plantId,
    required this.entryDate,
    required this.entryType,
    required this.title,
    required this.notes,
    this.condition,
    this.harvestQuantity,
    this.harvestUnit = '',
    this.weatherCondition,
    this.weatherSummary = '',
  });
}
