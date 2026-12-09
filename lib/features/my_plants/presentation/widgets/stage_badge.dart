import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/plant.dart';
import '../my_plants_icons.dart';

/// Small pill with the growth stage.
class StageBadge extends StatelessWidget {
  final GrowthStage stage;

  const StageBadge({super.key, required this.stage});

  @override
  Widget build(BuildContext context) {
    final finished = stage == GrowthStage.finished;
    return _Pill(
      icon: stage.icon,
      label: stage.label,
      background: finished
          ? AppColors.line
          : AppColors.moss.withValues(alpha: 0.25),
      foreground: finished ? AppColors.muted : AppColors.primaryDark,
    );
  }
}

/// Pill with the latest check-in when it needs attention.
class AttentionBadge extends StatelessWidget {
  final PlantCondition condition;

  const AttentionBadge({super.key, required this.condition});

  @override
  Widget build(BuildContext context) {
    return _Pill(
      icon: Icons.warning_amber_rounded,
      label: condition.label,
      background: AppColors.sun.withValues(alpha: 0.3),
      foreground: AppColors.warn,
    );
  }
}

class _Pill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;

  const _Pill({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foreground),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: foreground, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
