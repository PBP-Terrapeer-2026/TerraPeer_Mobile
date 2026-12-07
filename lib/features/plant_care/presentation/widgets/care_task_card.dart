import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/care_task.dart';

class CareTaskCard extends StatelessWidget {
  final CareTask task;
  final String plantName;
  final bool isBusy;
  final VoidCallback onTap;
  final VoidCallback onToggleCompletion;
  final VoidCallback? onLongPress;

  const CareTaskCard({
    super.key,
    required this.task,
    required this.plantName,
    required this.isBusy,
    required this.onTap,
    required this.onToggleCompletion,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final badgeStyle = _ActionBadgeStyle.from(task.actionType, colors);

    final subtitleParts = <String>[
      plantName,
      formatCareDate(task.dueDate),
      if (task.repeatEvery != null) task.repeatLabel,
    ];

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: task.isPending ? onLongPress : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              SizedBox(
                width: 40,
                height: 40,
                child: isBusy
                    ? const Center(
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : IconButton(
                        padding: EdgeInsets.zero,
                        tooltip: task.isCompleted
                            ? 'Batalkan selesai'
                            : 'Tandai selesai',
                        onPressed: onToggleCompletion,
                        icon: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: task.isCompleted
                                ? colors.primary
                                : Colors.transparent,
                            border: Border.all(
                              color: task.isCompleted
                                  ? colors.primary
                                  : (task.isOverdue
                                      ? colors.error
                                      : AppColors.primary),
                              width: 1.8,
                            ),
                          ),
                          child: task.isCompleted
                              ? Icon(
                                  Icons.check,
                                  size: 15,
                                  color: colors.onPrimary,
                                )
                              : null,
                        ),
                      ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: badgeStyle.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  badgeStyle.icon,
                  size: 20,
                  color: badgeStyle.foreground,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        decoration: task.isCompleted
                            ? TextDecoration.lineThrough
                            : null,
                        color: task.isCompleted
                            ? AppColors.muted
                            : AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitleParts.join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: task.isOverdue
                            ? colors.error
                            : AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Detail tugas',
                onPressed: onTap,
                constraints: const BoxConstraints.tightFor(width: 34, height: 34),
                padding: EdgeInsets.zero,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.paper.withValues(alpha: 0.7),
                  side: const BorderSide(color: AppColors.line),
                ),
                icon: const Icon(
                  Icons.more_horiz,
                  size: 18,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionBadgeStyle {
  final IconData icon;
  final Color background;
  final Color foreground;

  const _ActionBadgeStyle({
    required this.icon,
    required this.background,
    required this.foreground,
  });

  factory _ActionBadgeStyle.from(String actionType, ColorScheme colors) {
    switch (actionType) {
      case CareActionTypes.watering:
        return _ActionBadgeStyle(
          icon: Icons.water_drop_outlined,
          background: colors.primary.withValues(alpha: 0.11),
          foreground: colors.primary,
        );
      case CareActionTypes.inspection:
        return _ActionBadgeStyle(
          icon: Icons.visibility_outlined,
          background: AppColors.sun.withValues(alpha: 0.22),
          foreground: AppColors.warn,
        );
      case CareActionTypes.pruning:
        return _ActionBadgeStyle(
          icon: Icons.content_cut_outlined,
          background: AppColors.moss.withValues(alpha: 0.24),
          foreground: colors.primary,
        );
      case CareActionTypes.fertilizing:
        return _ActionBadgeStyle(
          icon: Icons.eco_outlined,
          background: AppColors.moss.withValues(alpha: 0.24),
          foreground: colors.primary,
        );
      case CareActionTypes.repotting:
        return _ActionBadgeStyle(
          icon: Icons.yard_outlined,
          background: AppColors.clay.withValues(alpha: 0.14),
          foreground: AppColors.clay,
        );
      default:
        return _ActionBadgeStyle(
          icon: Icons.spa_outlined,
          background: AppColors.paper,
          foreground: colors.primary,
        );
    }
  }
}

String formatCareDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}
