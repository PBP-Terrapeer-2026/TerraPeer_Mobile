import '../../domain/entities/care_plant.dart';

class CarePlantModel extends CarePlant {
  const CarePlantModel({
    required super.id,
    required super.name,
    required super.speciesName,
    required super.status,
  });

  factory CarePlantModel.fromJson(Map<String, dynamic> json) {
    final stage = (json['growth_stage'] as String?) ?? '';
    final statusField = json['status'] as String?;
    final status = (statusField != null && statusField.isNotEmpty)
        ? statusField
        : (stage == 'finished' ? 'finished' : 'active');
    return CarePlantModel(
      id: (json['id'] as num).toInt(),
      name: (json['name'] as String?) ?? '',
      speciesName: (json['species_name'] as String?) ?? '',
      status: status,
    );
  }
}

class CareSpaceModel extends CareSpace {
  const CareSpaceModel({
    required super.id,
    required super.name,
    required super.city,
    required super.region,
    required super.country,
    required super.timezone,
  });

  factory CareSpaceModel.fromJson(Map<String, dynamic> json) {
    return CareSpaceModel(
      id: (json['id'] as num).toInt(),
      name: (json['name'] as String?) ?? '',
      city: (json['city'] as String?) ?? '',
      region: (json['region'] as String?) ?? '',
      country: (json['country'] as String?) ?? '',
      timezone: (json['timezone'] as String?) ?? 'Asia/Jakarta',
    );
  }
}
