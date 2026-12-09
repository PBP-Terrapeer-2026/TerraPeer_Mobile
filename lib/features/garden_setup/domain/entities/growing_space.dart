class GrowingSpace {
  final int id;
  final String name;
  final String environment;
  final String spaceType;
  final String otherSpaceType;

  final int geocodingId;
  final String city;
  final String region;
  final String country;
  final double latitude;
  final double longitude;
  final String timezone;

  final String sunlightRange;
  final String lightExposure;
  final String growingMedium;
  final String rainAccess;
  final String supportAvailable;

  final int potCapacity;
  final String careAvailability;
  final String notes;

  final DateTime createdAt;
  final DateTime updatedAt;

  const GrowingSpace({
    required this.id,
    required this.name,
    required this.environment,
    required this.spaceType,
    this.otherSpaceType = '',
    required this.geocodingId,
    required this.city,
    required this.region,
    required this.country,
    required this.latitude,
    required this.longitude,
    required this.timezone,
    required this.sunlightRange,
    required this.lightExposure,
    required this.growingMedium,
    required this.rainAccess,
    required this.supportAvailable,
    required this.potCapacity,
    required this.careAvailability,
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
  });
}
