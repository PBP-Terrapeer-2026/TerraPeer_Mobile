import 'package:flutter/material.dart';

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
    final monday = today
        .subtract(Duration(days: today.weekday - 1))
        .add(Duration(days: weekOffset * 7));
    final days = [
      for (var i = 0; i < 7; i++) monday.add(Duration(days: i)),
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
          icon: const Icon(Icons.chevron_left, size: 20, color: AppColors.muted),
        ),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < days.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  _DayPill(
                    weekdayLabel: shortDays[days[i].weekday - 1],
                    day: days[i],
                    isToday: isSameCareDay(days[i], today),
                    isSelected: selectedDate != null &&
                        isSameCareDay(days[i], selectedDate!),
                    hasPending: pendingCountForDate(days[i]) > 0,
                    onTap: () => onSelectDate(days[i]),
                  ),
                ],
              ],
            ),
          ),
        ),
        IconButton(
          tooltip: 'Pekan berikutnya',
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 28, height: 48),
          onPressed: onNextWeek,
          icon:
              const Icon(Icons.chevron_right, size: 20, color: AppColors.muted),
        ),
      ],
    );
  }
}

class _DayPill extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final Color bg = isSelected
        ? colors.primary
        : const Color(0xFFECEAD8);
    final Color fg = isSelected ? colors.onPrimary : AppColors.ink;
    final Color subFg = isSelected
        ? colors.onPrimary.withValues(alpha: 0.85)
        : AppColors.muted;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        width: 46,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          border: isToday && !isSelected
              ? Border.all(color: colors.primary, width: 1.4)
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              weekdayLabel,
              style: textTheme.labelSmall?.copyWith(
                color: subFg,
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${day.day}',
              style: textTheme.headlineSmall?.copyWith(
                fontSize: 16,
                height: 1.2,
                color: fg,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 3),
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: hasPending
                    ? (isSelected ? colors.onPrimary : colors.primary)
                    : Colors.transparent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
