import '../../domain/entities/growing_space.dart';
import '../../domain/entities/growing_space_input.dart';

class GrowingSpaceModel extends GrowingSpace {
  const GrowingSpaceModel({
    required super.id,
    required super.name,
    required super.environment,
    required super.spaceType,
    super.otherSpaceType = '',
    required super.geocodingId,
    required super.city,
    required super.region,
    required super.country,
    required super.latitude,
    required super.longitude,
    required super.timezone,
    required super.sunlightRange,
    required super.lightExposure,
    required super.growingMedium,
    required super.rainAccess,
    required super.supportAvailable,
    required super.potCapacity,
    required super.careAvailability,
    super.notes = '',
    required super.createdAt,
    required super.updatedAt,
  });

  factory GrowingSpaceModel.fromJson(Map<String, dynamic> json) {
    return GrowingSpaceModel(
      id: _toInt(json['id']),
      name: _toString(json['name']),
      environment: _toString(json['environment']),
      spaceType: _toString(json['space_type']),
      otherSpaceType: _toString(json['other_space_type']),
      geocodingId: _toInt(json['geocoding_id']),
      city: _toString(json['city']),
      region: _toString(json['region']),
      country: _toString(json['country']),
      latitude: _toDouble(json['latitude']),
      longitude: _toDouble(json['longitude']),
      timezone: _toString(json['timezone']),
      sunlightRange: _toString(json['sunlight_range']),
      lightExposure: _toString(json['light_exposure']),
      growingMedium: _toString(json['growing_medium']),
      rainAccess: _toString(json['rain_access']),
      supportAvailable: _toString(json['support_available']),
      potCapacity: _toInt(json['pot_capacity']),
      careAvailability: _toString(json['care_availability']),
      notes: _toString(json['notes']),
      createdAt: DateTime.parse(_toString(json['created_at'])),
      updatedAt: DateTime.parse(_toString(json['updated_at'])),
    );
  }

  static Map<String, dynamic> toRequestJson(GrowingSpaceInput input) {
    return {
      'name': input.name.trim(),
      'environment': input.environment,
      'space_type': input.spaceType,
      'other_space_type': input.otherSpaceType.trim(),
      'geocoding_id': input.geocodingId,
      'city': input.location.name,
      'region': input.location.region,
      'country': input.location.country,
      'latitude': input.location.latitude.toStringAsFixed(6),
      'longitude': input.location.longitude.toStringAsFixed(6),
      'timezone': input.location.timezone,
      'sunlight_range': input.sunlightRange,
      'light_exposure': input.lightExposure,
      'growing_medium': input.growingMedium,
      'rain_access': input.rainAccess,
      'support_available': input.supportAvailable,
      'pot_capacity': input.potCapacity,
      'care_availability': input.careAvailability,
      'notes': input.notes.trim(),
    };
  }

  static int _toInt(Object? value) {
    if (value is num) return value.toInt();
    return int.parse(value.toString());
  }

  static double _toDouble(Object? value) {
    if (value is num) return value.toDouble();
    return double.parse(value.toString());
  }

  static String _toString(Object? value) {
    return value?.toString() ?? '';
  }
}
