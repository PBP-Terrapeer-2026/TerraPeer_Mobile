class CarePlant {
  final int id;
  final String name;
  final String speciesName;
  final String status;

  const CarePlant({
    required this.id,
    required this.name,
    required this.speciesName,
    required this.status,
  });

  bool get isActive => status != 'finished';
}

class CareSpace {
  final int id;
  final String name;
  final String city;
  final String region;
  final String country;
  final String timezone;

  const CareSpace({
    required this.id,
    required this.name,
    required this.city,
    required this.region,
    required this.country,
    required this.timezone,
  });

  String get locationLabel {
    final parts = [city, region, country]
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    return parts.isEmpty ? name : parts.join(', ');
  }
}
