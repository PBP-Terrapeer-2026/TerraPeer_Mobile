import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/care_task.dart';
import '../providers/plant_care_provider.dart';
import 'care_formatters.dart';

class CareTaskCard extends StatefulWidget {
  final CareTask task;
  final String plantName;
  final CareWeatherAdvice? weatherAdvice;
  final bool isBusy;
  final VoidCallback onTap;
  final VoidCallback onToggleCompletion;
  final VoidCallback? onSnooze;
  final VoidCallback? onLongPress;

  const CareTaskCard({
    super.key,
    required this.task,
    required this.plantName,
    this.weatherAdvice,
    required this.isBusy,
    required this.onTap,
    required this.onToggleCompletion,
    this.onSnooze,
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
    final advice = task.isPending ? widget.weatherAdvice : null;
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final visual = CareActionVisual.from(task.actionType, colors);

    final subtitleParts = <String>[
      widget.plantName,
      formatCareDate(task.dueDate),
      if (task.repeatEvery != null) task.repeatLabel,
    ];

    final bool showBadges = task.isOverdue || advice != null;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      // Animasi sentuhan (scale saat ditekan di Android) & efek hover halus (Web/Desktop) berdurasi 140-200ms.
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 40,
                      height: 40,
                      child: widget.isBusy
                          ? const Center(
                              child: SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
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
                                // Lingkaran centang beranimasi saat status tugas berubah selesai / batal selesai.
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
                              color: AppColors.muted,
                            ),
                          ),
                          // Baris pill status di bawah subtitle (Terlambat, Saran cuaca, Tunda besok) agar tidak sempit di kanan.
                          if (showBadges) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                if (task.isOverdue)
                                  const _CardBadgePill(
                                    icon: Icons.error_outline,
                                    label: 'Terlambat',
                                    background: Color(0xFFF6E2DF),
                                    foreground: AppColors.danger,
                                  ),
                                if (advice != null)
                                  _CardBadgePill(
                                    icon:
                                        advice.tone ==
                                            CareWeatherAdviceTone.rain
                                        ? Icons.umbrella_outlined
                                        : Icons.wb_sunny_outlined,
                                    label: advice.badgeText,
                                    background:
                                        advice.tone ==
                                            CareWeatherAdviceTone.rain
                                        ? const Color(0xFFE3EFF7)
                                        : const Color(0xFFF8ECCE),
                                    foreground:
                                        advice.tone ==
                                            CareWeatherAdviceTone.rain
                                        ? const Color(0xFF235270)
                                        : AppColors.warn,
                                  ),
                                if (advice != null &&
                                    advice.suggestSnooze &&
                                    widget.onSnooze != null)
                                  _CardBadgePill(
                                    icon: Icons.snooze_outlined,
                                    label: 'Tunda besok',
                                    background: AppColors.paper,
                                    foreground: AppColors.primary,
                                    borderColor: AppColors.primary,
                                    onTap: widget.onSnooze,
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Detail tugas',
                      onPressed: widget.onTap,
                      constraints: const BoxConstraints.tightFor(
                        width: 34,
                        height: 34,
                      ),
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

class _CardBadgePill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;
  final Color? borderColor;
  final VoidCallback? onTap;

  const _CardBadgePill({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
    this.borderColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
        border: borderColor == null ? null : Border.all(color: borderColor!),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: foreground),
          const SizedBox(width: 4),
          // Flexible menjaga label pill terpotong rapi (`ellipsis`) dan tidak overflow di layar sempit.
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: foreground, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return pill;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: pill,
    );
  }
}
