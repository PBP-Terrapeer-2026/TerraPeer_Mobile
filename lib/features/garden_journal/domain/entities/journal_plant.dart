class JournalPlant {
  final int id;
  final String name;
  final String speciesName;
  final String growthStage;
  final String status;
  final String? spaceName;

  const JournalPlant({
    required this.id,
    required this.name,
    required this.speciesName,
    required this.growthStage,
    required this.status,
    this.spaceName,
  });

  String get stageLabel {
    if (growthStage.isEmpty) return 'Growing';
    return '${growthStage[0].toUpperCase()}${growthStage.substring(1)}';
  }

  String get subtitle {
    final locationOrSpecies =
        (spaceName != null && spaceName!.trim().isNotEmpty)
        ? spaceName!.trim()
        : speciesName.trim();
    if (locationOrSpecies.isEmpty) return stageLabel;
    return '$locationOrSpecies · $stageLabel';
  }

  JournalPlant copyWith({String? spaceName}) {
    return JournalPlant(
      id: id,
      name: name,
      speciesName: speciesName,
      growthStage: growthStage,
      status: status,
      spaceName: spaceName ?? this.spaceName,
    );
  }
}
