import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/journal_entry.dart';

class JournalEventStyle {
  final Color circleBackground;
  final Color pillBackground;
  final Color foreground;
  final Color selectedBackground;
  final IconData icon;

  const JournalEventStyle({
    required this.circleBackground,
    required this.pillBackground,
    required this.foreground,
    required this.selectedBackground,
    required this.icon,
  });

  static JournalEventStyle of(JournalEntryType type) {
    switch (type) {
      case JournalEntryType.growth:
        return const JournalEventStyle(
          circleBackground: Color(0xFFD5E7D3),
          pillBackground: Color(0xFFDCEBDC),
          foreground: AppColors.primary,
          selectedBackground: AppColors.primary,
          icon: Icons.eco_outlined,
        );
      case JournalEntryType.flowering:
        return const JournalEventStyle(
          circleBackground: Color(0xFFF3DCF0),
          pillBackground: Color(0xFFF3DDF0),
          foreground: Color(0xFF913B7B),
          selectedBackground: Color(0xFF913B7B),
          icon: Icons.filter_vintage_outlined,
        );
      case JournalEntryType.harvest:
        return const JournalEventStyle(
          circleBackground: Color(0xFFF3E7D2),
          pillBackground: Color(0xFFF3E8D2),
          foreground: Color(0xFF8B6220),
          selectedBackground: Color(0xFF8B6220),
          icon: Icons.shopping_basket_outlined,
        );
      case JournalEntryType.issue:
        return const JournalEventStyle(
          circleBackground: Color(0xFFF8D9D6),
          pillBackground: Color(0xFFFADBD8),
          foreground: AppColors.danger,
          selectedBackground: AppColors.danger,
          icon: Icons.bug_report_outlined,
        );
      case JournalEntryType.general:
        return const JournalEventStyle(
          circleBackground: Color(0xFFDCEAFB),
          pillBackground: Color(0xFFDFECFA),
          foreground: Color(0xFF2B547E),
          selectedBackground: Color(0xFF2B547E),
          icon: Icons.edit_note_outlined,
        );
    }
  }
}

class JournalDateFormatter {
  const JournalDateFormatter._();

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const _fullMonths = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const _shortWeekdays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static const _fullWeekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static String shortDate(DateTime date) {
    return '${date.day} ${_months[date.month - 1]} ${date.year}';
  }

  static String shortDayMonth(DateTime date) {
    return '${date.day} ${_months[date.month - 1]}';
  }

  static String monthYear(DateTime date) {
    return '${_fullMonths[date.month - 1]} ${date.year}';
  }

  static String timelineGroupHeader(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final target = DateTime(date.year, date.month, date.day);

    final weekday = _shortWeekdays[target.weekday - 1];
    final datePart = target.year == now.year
        ? shortDayMonth(target)
        : shortDate(target);
    final formatted = '$weekday, $datePart';

    if (target == today) return 'Today · $formatted';
    if (target == yesterday) return 'Yesterday · $formatted';
    return formatted;
  }

  static String fullPickerDate(DateTime date) {
    final weekday = _fullWeekdays[date.weekday - 1];
    final month = _fullMonths[date.month - 1];
    return '$weekday, ${date.day} $month ${date.year}';
  }

  static String pickerDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final base = shortDate(target);

    if (target == today) return 'Today, $base';
    if (target == today.subtract(const Duration(days: 1))) {
      return 'Yesterday, $base';
    }
    return base;
  }
}

IconData journalWeatherIcon(JournalWeatherCondition? condition) {
  switch (condition) {
    case JournalWeatherCondition.sunny:
    case JournalWeatherCondition.hot:
      return Icons.wb_sunny_outlined;
    case JournalWeatherCondition.partlyCloudy:
      return Icons.wb_cloudy_outlined;
    case JournalWeatherCondition.lightRain:
    case JournalWeatherCondition.heavyRain:
      return Icons.umbrella_outlined;
    case JournalWeatherCondition.stormy:
      return Icons.thunderstorm_outlined;
    case JournalWeatherCondition.windy:
      return Icons.air_outlined;
    case JournalWeatherCondition.cloudy:
    case JournalWeatherCondition.foggy:
    case JournalWeatherCondition.other:
    case null:
      return Icons.wb_sunny_outlined;
  }
}
