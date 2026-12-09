import 'location_option.dart';

class GrowingSpaceInput {
  final String name;
  final String environment;
  final String spaceType;
  final String otherSpaceType;

  final LocationOption location;

  final String sunlightRange;
  final String lightExposure;
  final String growingMedium;
  final String rainAccess;
  final String supportAvailable;

  final int potCapacity;
  final String careAvailability;
  final String notes;

  int get geocodingId => location.id;

  const GrowingSpaceInput({
    required this.name,
    required this.environment,
    required this.spaceType,
    this.otherSpaceType = '',
    required this.location,
    required this.sunlightRange,
    required this.lightExposure,
    required this.growingMedium,
    required this.rainAccess,
    required this.supportAvailable,
    required this.potCapacity,
    required this.careAvailability,
    this.notes = '',
  });
}
