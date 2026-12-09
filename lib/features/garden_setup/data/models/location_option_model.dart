import '../../domain/entities/location_option.dart';

class LocationOptionModel extends LocationOption {
  const LocationOptionModel({
    required super.id,
    required super.name,
    required super.region,
    required super.country,
    required super.latitude,
    required super.longitude,
    required super.timezone,
  });

  factory LocationOptionModel.fromJson(Map<String, dynamic> json) {
    return LocationOptionModel(
      id: _toInt(json['id']),
      name: json['name']?.toString() ?? '',
      region: json['region']?.toString() ?? '',
      country: json['country']?.toString() ?? '',
      latitude: _toDouble(json['latitude']),
      longitude: _toDouble(json['longitude']),
      timezone: json['timezone']?.toString() ?? '',
    );
  }

  static int _toInt(Object? value) {
    if (value is num) return value.toInt();
    return int.parse(value.toString());
  }

  static double _toDouble(Object? value) {
    if (value is num) return value.toDouble();
    return double.parse(value.toString());
  }
}
