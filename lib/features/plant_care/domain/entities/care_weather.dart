import 'care_plant.dart';

class CareWeatherDay {
  final DateTime date;
  final num? low;
  final num? high;
  final num? rain;
  final num? mm;
  final String label;
  final String style;
  final String icon;

  const CareWeatherDay({
    required this.date,
    required this.low,
    required this.high,
    required this.rain,
    required this.mm,
    required this.label,
    required this.style,
    required this.icon,
  });
}

class CareWeather {
  final int plantId;
  final String plantName;
  final CareSpace? space;
  final String state;
  final bool demo;
  final List<CareWeatherDay> days;

  const CareWeather({
    required this.plantId,
    required this.plantName,
    required this.space,
    required this.state,
    required this.demo,
    required this.days,
  });

  bool get hasLocation => space != null && state != 'no-location';
}
