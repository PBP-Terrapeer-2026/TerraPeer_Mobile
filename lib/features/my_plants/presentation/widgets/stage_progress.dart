import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/plant.dart';
import '../my_plants_icons.dart';

/// The five growth stages as a row of dots; reached stages are filled.
///
/// Every stage gets an equal share of the width and its label shrinks to fit,
/// so the row never overflows on narrow phones or with large text.
class StageProgress extends StatelessWidget {
  final GrowthStage current;

  const StageProgress({super.key, required this.current});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    const stages = GrowthStage.values;
    Color lineColor(bool reached) =>
        reached ? AppColors.primary : AppColors.line;
    return Semantics(
      label:
          'Tahap ${current.index + 1} dari ${stages.length}: ${current.label}',
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final stage in stages)
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: stage.index == 0
                            ? const SizedBox.shrink()
                            : Container(
                                height: 2,
                                color: lineColor(stage.index <= current.index),
                              ),
                      ),
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: stage.index <= current.index
                            ? AppColors.primary
                            : AppColors.line,
                        foregroundColor: stage.index <= current.index
                            ? AppColors.onPrimary
                            : AppColors.muted,
                        child: Icon(stage.icon, size: 16),
                      ),
                      Expanded(
                        child: stage.index == stages.length - 1
                            ? const SizedBox.shrink()
                            : Container(
                                height: 2,
                                color: lineColor(stage.index < current.index),
                              ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        stage.label,
                        maxLines: 1,
                        style: textTheme.labelSmall?.copyWith(
                          fontWeight: stage == current
                              ? FontWeight.w700
                              : FontWeight.w400,
                          color: stage == current
                              ? AppColors.ink
                              : AppColors.muted,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
