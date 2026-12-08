import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/care_task.dart';
import 'care_formatters.dart';

class CareTaskCard extends StatefulWidget {
  final CareTask task;
  final String plantName;
  final bool rainExpected;
  final bool isBusy;
  final VoidCallback onTap;
  final VoidCallback onToggleCompletion;
  final VoidCallback? onLongPress;

  const CareTaskCard({
    super.key,
    required this.task,
    required this.plantName,
    this.rainExpected = false,
    required this.isBusy,
    required this.onTap,
    required this.onToggleCompletion,
    this.onLongPress,
  });

  @override
  State<CareTaskCard> createState() => _CareTaskCardState();
}

class _CareTaskCardState extends State<CareTaskCard> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final visual = CareActionVisual.from(task.actionType, colors);

    final subtitleParts = <String>[
      widget.plantName,
      formatCareDate(task.dueDate),
      if (task.repeatEvery != null) task.repeatLabel,
    ];

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: _pressed ? 0.988 : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          opacity: task.isCompleted ? 0.78 : 1.0,
          duration: const Duration(milliseconds: 200),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: _hovered
                    ? colors.primary.withValues(alpha: 0.38)
                    : AppColors.line,
              ),
              boxShadow: _hovered
                  ? [
                      BoxShadow(
                        color: AppColors.ink.withValues(alpha: 0.07),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : const [],
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onHighlightChanged: (active) => setState(() => _pressed = active),
              onTap: widget.onTap,
              onLongPress: task.isPending ? widget.onLongPress : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                child: Row(
                  children: [
                    SizedBox(
                      width: 40,
                      height: 40,
                      child: widget.isBusy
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
                              onPressed: widget.onToggleCompletion,
                              icon: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                curve: Curves.easeOutCubic,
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
                                    width: 1.6,
                                  ),
                                ),
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 180),
                                  switchInCurve: Curves.easeOutBack,
                                  child: task.isCompleted
                                      ? Icon(
                                          Icons.check,
                                          key: const ValueKey('checked'),
                                          size: 15,
                                          color: colors.onPrimary,
                                        )
                                      : const SizedBox.shrink(
                                          key: ValueKey('unchecked'),
                                        ),
                                ),
                              ),
                            ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: visual.background,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        visual.icon,
                        size: 20,
                        color: visual.foreground,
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
                              fontWeight: FontWeight.w400,
                              color: task.isOverdue
                                  ? colors.error
                                  : AppColors.muted,
                            ),
                          ),
                          if (widget.rainExpected && task.isPending) ...[
                            const SizedBox(height: 3),
                            Text(
                              'Hujan diperkirakan — cek tanah dulu',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.labelSmall?.copyWith(
                                color: const Color(0xFF367093),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (task.isOverdue) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF6E2DF),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.error_outline,
                              size: 12,
                              color: AppColors.danger,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Terlambat',
                              style: textTheme.labelSmall?.copyWith(
                                color: AppColors.danger,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Detail tugas',
                      onPressed: widget.onTap,
                      constraints:
                          const BoxConstraints.tightFor(width: 34, height: 34),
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
          ),
        ),
      ),
    );
  }
}
