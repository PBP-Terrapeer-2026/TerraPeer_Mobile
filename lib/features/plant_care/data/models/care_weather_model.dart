import '../../domain/entities/care_weather.dart';
import 'care_plant_model.dart';

class CareWeatherDayModel extends CareWeatherDay {
  const CareWeatherDayModel({
    required super.date,
    required super.low,
    required super.high,
    required super.rain,
    required super.mm,
    required super.label,
    required super.style,
    required super.icon,
  });

  factory CareWeatherDayModel.fromJson(Map<String, dynamic> json) {
    final parsed = DateTime.tryParse((json['date'] as String?) ?? '');
    final now = DateTime.now();
    return CareWeatherDayModel(
      date: parsed != null
          ? DateTime(parsed.year, parsed.month, parsed.day)
          : DateTime(now.year, now.month, now.day),
      low: json['low'] as num?,
      high: json['high'] as num?,
      rain: json['rain'] as num?,
      mm: json['mm'] as num?,
      label: (json['label'] as String?) ?? '',
      style: (json['style'] as String?) ?? 'cloudy',
      icon: (json['icon'] as String?) ?? 'cloud',
    );
  }
}

class CareWeatherModel extends CareWeather {
  const CareWeatherModel({
    required super.plantId,
    required super.plantName,
    required super.space,
    required super.state,
    required super.demo,
    required super.days,
  });

  factory CareWeatherModel.fromJson(Map<String, dynamic> json) {
    final rawSpace = json['space'];
    final rawDays = json['days'];
    return CareWeatherModel(
      plantId: (json['plant_id'] as num?)?.toInt() ?? 0,
      plantName: (json['plant_name'] as String?) ?? '',
      space: rawSpace is Map
          ? CareSpaceModel.fromJson(Map<String, dynamic>.from(rawSpace))
          : null,
      state: (json['state'] as String?) ?? 'no-location',
      demo: (json['demo'] as bool?) ?? false,
      days: rawDays is List
          ? rawDays
                .whereType<Map>()
                .map(
                  (item) => CareWeatherDayModel.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList()
          : const [],
    );
  }
}
