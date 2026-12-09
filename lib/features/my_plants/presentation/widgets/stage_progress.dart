import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/plant.dart';
import '../my_plants_icons.dart';

/// The five growth stages as a row of dots; reached stages are filled.
class StageProgress extends StatelessWidget {
  final GrowthStage current;

  const StageProgress({super.key, required this.current});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      label: 'Tahap ${current.index + 1} dari ${GrowthStage.values.length}: ${current.label}',
      excludeSemantics: true,
      child: Row(
        children: [
          for (final stage in GrowthStage.values) ...[
            if (stage.index > 0)
              Expanded(
                child: Container(
                  height: 2,
                  margin: const EdgeInsets.only(bottom: 22),
                  color: stage.index <= current.index ? AppColors.primary : AppColors.line,
                ),
              ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: stage.index <= current.index ? AppColors.primary : AppColors.line,
                  foregroundColor: stage.index <= current.index ? AppColors.onPrimary : AppColors.muted,
                  child: Icon(stage.icon, size: 16),
                ),
                const SizedBox(height: 4),
                Text(
                  stage.label,
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: stage == current ? FontWeight.w700 : FontWeight.w400,
                    color: stage == current ? AppColors.ink : AppColors.muted,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
