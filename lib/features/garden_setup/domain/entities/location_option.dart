class LocationOption {
  final int id;
  final String name;
  final String region;
  final String country;
  final double latitude;
  final double longitude;
  final String timezone;

  const LocationOption({
    required this.id,
    required this.name,
    required this.region,
    required this.country,
    required this.latitude,
    required this.longitude,
    required this.timezone,
  });

  String get displayName {
    if (region.isEmpty) {
      return '$name, $country';
    }

    return '$name, $region, $country';
  }
}
