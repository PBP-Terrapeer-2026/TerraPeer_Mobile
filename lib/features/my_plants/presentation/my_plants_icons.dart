import 'package:material_ui/material_ui.dart';

import '../domain/entities/plant.dart';

/// Icons for the domain enums, kept here so `domain/` stays plain Dart.
extension GrowthStageIcon on GrowthStage {
  IconData get icon => switch (this) {
        GrowthStage.growing => Icons.spa_outlined,
        GrowthStage.flowering => Icons.local_florist_outlined,
        GrowthStage.fruiting => Icons.eco_outlined,
        GrowthStage.harvesting => Icons.agriculture_outlined,
        GrowthStage.finished => Icons.flag_outlined,
      };
}

extension PlantConditionIcon on PlantCondition {
  IconData get icon => switch (this) {
        PlantCondition.normal => Icons.check_circle_outline,
        PlantCondition.wilting => Icons.water_drop_outlined,
        PlantCondition.yellowLeaves => Icons.energy_savings_leaf_outlined,
        PlantCondition.pests => Icons.bug_report_outlined,
        PlantCondition.drySoil => Icons.grain,
        PlantCondition.overwatered => Icons.water_outlined,
      };
}
