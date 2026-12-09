import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import 'care_formatters.dart';

class CareWeekCalendarStrip extends StatelessWidget {
  final int weekOffset;
  final DateTime? selectedDate;
  final int Function(DateTime date) pendingCountForDate;
  final VoidCallback onPreviousWeek;
  final VoidCallback onNextWeek;
  final ValueChanged<DateTime> onSelectDate;

  const CareWeekCalendarStrip({
    super.key,
    required this.weekOffset,
    required this.selectedDate,
    required this.pendingCountForDate,
    required this.onPreviousWeek,
    required this.onNextWeek,
    required this.onSelectDate,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    // Aritmetika kalender (bukan Duration 24 jam) agar akurat di zona waktu dengan DST.
    final monday = DateTime(
      today.year,
      today.month,
      today.day - (today.weekday - 1) + (weekOffset * 7),
    );
    final days = [
      for (var i = 0; i < 7; i++)
        DateTime(monday.year, monday.month, monday.day + i),
    ];

    const shortDays = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

    return Row(
      children: [
        IconButton(
          tooltip: 'Pekan sebelumnya',
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 28, height: 48),
          onPressed: onPreviousWeek,
          icon: const Icon(
            Icons.chevron_left,
            size: 20,
            color: AppColors.muted,
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.04, 0),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            ),
            child: SingleChildScrollView(
              key: ValueKey<int>(weekOffset),
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              child: Row(
                children: [
                  for (var i = 0; i < days.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    _DayPill(
                      weekdayLabel: shortDays[days[i].weekday - 1],
                      day: days[i],
                      isToday: isSameCareDay(days[i], today),
                      isSelected:
                          selectedDate != null &&
                          isSameCareDay(days[i], selectedDate!),
                      hasPending: pendingCountForDate(days[i]) > 0,
                      onTap: () => onSelectDate(days[i]),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Pekan berikutnya',
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 28, height: 48),
          onPressed: onNextWeek,
          icon: const Icon(
            Icons.chevron_right,
            size: 20,
            color: AppColors.muted,
          ),
        ),
      ],
    );
  }
}

class _DayPill extends StatefulWidget {
  final String weekdayLabel;
  final DateTime day;
  final bool isToday;
  final bool isSelected;
  final bool hasPending;
  final VoidCallback onTap;

  const _DayPill({
    required this.weekdayLabel,
    required this.day,
    required this.isToday,
    required this.isSelected,
    required this.hasPending,
    required this.onTap,
  });

  @override
  State<_DayPill> createState() => _DayPillState();
}

class _DayPillState extends State<_DayPill> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final Color bg = widget.isSelected
        ? colors.primary
        : (_hovered ? const Color(0xFFE3E0CA) : const Color(0xFFECEAD8));
    final Color fg = widget.isSelected ? colors.onPrimary : AppColors.ink;
    final Color subFg = widget.isSelected
        ? colors.onPrimary.withValues(alpha: 0.85)
        : AppColors.muted;
    final double scale = _pressed ? 0.94 : (_hovered ? 1.05 : 1.0);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: scale,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onHighlightChanged: (active) => setState(() => _pressed = active),
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            width: 46,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(14),
              border: widget.isToday && !widget.isSelected
                  ? Border.all(color: colors.primary, width: 1.4)
                  : (_hovered && !widget.isSelected
                        ? Border.all(color: AppColors.lineStrong)
                        : null),
              boxShadow: (widget.isSelected || _hovered)
                  ? [
                      BoxShadow(
                        color: AppColors.ink.withValues(
                          alpha: widget.isSelected ? 0.14 : 0.08,
                        ),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : const [],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.weekdayLabel,
                  style: textTheme.labelSmall?.copyWith(
                    color: subFg,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${widget.day.day}',
                  style: textTheme.headlineSmall?.copyWith(
                    fontSize: 16,
                    height: 1.2,
                    color: fg,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                AnimatedScale(
                  scale: widget.hasPending ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: widget.hasPending
                          ? (widget.isSelected
                                ? colors.onPrimary
                                : colors.primary)
                          : Colors.transparent,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
