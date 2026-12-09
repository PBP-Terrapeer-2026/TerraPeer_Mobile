// Domain layer: plain Dart, no Flutter or HTTP imports (icons live in
// `presentation/my_plants_icons.dart`).

/// Growth stages, in order. Values match `Plant.Stage` on the server.
enum GrowthStage {
  growing('growing', 'Tumbuh'),
  flowering('flowering', 'Berbunga'),
  fruiting('fruiting', 'Berbuah'),
  harvesting('harvesting', 'Panen'),
  finished('finished', 'Selesai');

  final String value;
  final String label;

  const GrowthStage(this.value, this.label);

  static GrowthStage fromValue(String? value) => values.firstWhere(
    (s) => s.value == value,
    orElse: () => GrowthStage.growing,
  );
}

/// Daily check-in options. Values match `PlantCheckIn.Condition`.
enum PlantCondition {
  normal('normal', 'Tumbuh normal'),
  wilting('wilting', 'Layu'),
  yellowLeaves('yellow_leaves', 'Daun menguning'),
  pests('pests', 'Ada hama'),
  drySoil('dry_soil', 'Tanah kering'),
  overwatered('overwatered', 'Kelebihan air');

  final String value;
  final String label;

  const PlantCondition(this.value, this.label);

  bool get needsAttention => this != PlantCondition.normal;

  static PlantCondition? fromValue(String? value) {
    for (final c in values) {
      if (c.value == value) return c;
    }
    return null;
  }
}

/// A plant in the user's garden, as shown in the list and on the detail page.
class Plant {
  final int id;
  final String name;
  final String speciesName;
  final DateTime plantedOn;
  final GrowthStage stage;
  final int daysGrowing;
  final String notes;
  final int? perenualSpeciesId;
  final String? coverPhotoUrl;
  final PlantCondition? latestCondition;
  final int photoCount;
  final int checkInCount;

  const Plant({
    required this.id,
    required this.name,
    required this.speciesName,
    required this.plantedOn,
    required this.stage,
    required this.daysGrowing,
    this.notes = '',
    this.perenualSpeciesId,
    this.coverPhotoUrl,
    this.latestCondition,
    this.photoCount = 0,
    this.checkInCount = 0,
  });

  bool get isFinished => stage == GrowthStage.finished;
  bool get needsAttention => latestCondition?.needsAttention ?? false;

  Plant copyWith({
    GrowthStage? stage,
    String? coverPhotoUrl,
    PlantCondition? latestCondition,
    bool clearLatestCondition = false,
    int? photoCount,
    int? checkInCount,
  }) {
    return Plant(
      id: id,
      name: name,
      speciesName: speciesName,
      plantedOn: plantedOn,
      stage: stage ?? this.stage,
      daysGrowing: daysGrowing,
      notes: notes,
      perenualSpeciesId: perenualSpeciesId,
      coverPhotoUrl: coverPhotoUrl ?? this.coverPhotoUrl,
      latestCondition: clearLatestCondition
          ? null
          : (latestCondition ?? this.latestCondition),
      photoCount: photoCount ?? this.photoCount,
      checkInCount: checkInCount ?? this.checkInCount,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Plant &&
      other.id == id &&
      other.name == name &&
      other.speciesName == speciesName &&
      other.plantedOn == plantedOn &&
      other.stage == stage &&
      other.notes == notes &&
      other.coverPhotoUrl == coverPhotoUrl &&
      other.latestCondition == latestCondition &&
      other.photoCount == photoCount &&
      other.checkInCount == checkInCount;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    speciesName,
    plantedOn,
    stage,
    notes,
    coverPhotoUrl,
    latestCondition,
    photoCount,
    checkInCount,
  );
}

/// Values sent when adding or editing a plant. The stage is not here: it
/// changes through [MyPlantsRepository.changeStage], which needs a photo.
class PlantDraft {
  final String name;
  final String speciesName;
  final DateTime plantedOn;
  final String notes;
  final int? perenualSpeciesId;

  const PlantDraft({
    required this.name,
    required this.speciesName,
    required this.plantedOn,
    this.notes = '',
    this.perenualSpeciesId,
  });
}
