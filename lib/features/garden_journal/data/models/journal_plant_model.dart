import '../../domain/entities/journal_plant.dart';

class JournalPlantModel {
  const JournalPlantModel._();

  static JournalPlant fromJson(Map<String, dynamic> json) {
    return JournalPlant(
      id: (json['id'] as num).toInt(),
      name: (json['name'] as String?) ?? '',
      speciesName: (json['species_name'] as String?) ?? '',
      growthStage: (json['growth_stage'] as String?) ?? 'growing',
      status: (json['status'] as String?) ?? 'active',
      spaceName: json['space_name'] as String?,
    );
  }
}
