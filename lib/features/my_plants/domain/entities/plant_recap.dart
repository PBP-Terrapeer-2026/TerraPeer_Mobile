import 'plant.dart';
import 'plant_photo.dart';

/// How long the plant stayed in one stage.
class StageSegment {
  final GrowthStage stage;
  final DateTime start;
  final int days;

  const StageSegment({
    required this.stage,
    required this.start,
    required this.days,
  });
}

/// Photos taken during one stage.
class RecapChapter {
  final GrowthStage stage;
  final int day;
  final List<PlantPhoto> photos;

  const RecapChapter({
    required this.stage,
    required this.day,
    required this.photos,
  });
}

class ConditionCount {
  final PlantCondition condition;
  final int count;

  const ConditionCount({required this.condition, required this.count});
}

/// Growing recap (`GET /my-plants/{id}/recap/`), the same numbers the
/// website's recap page shows.
class PlantRecap {
  final Plant plant;
  final bool finished;
  final int totalDays;
  final int stagesReached;
  final int photoCount;
  final List<StageSegment> segments;
  final StageSegment? longestStage;
  final List<RecapChapter> chapters;
  final PlantPhoto? firstPhoto;
  final PlantPhoto? lastPhoto;
  final int checkInTotal;
  final int? healthyPercent;
  final List<ConditionCount> conditions;

  const PlantRecap({
    required this.plant,
    required this.finished,
    required this.totalDays,
    required this.stagesReached,
    required this.photoCount,
    required this.segments,
    required this.longestStage,
    required this.chapters,
    required this.firstPhoto,
    required this.lastPhoto,
    required this.checkInTotal,
    required this.healthyPercent,
    required this.conditions,
  });
}
