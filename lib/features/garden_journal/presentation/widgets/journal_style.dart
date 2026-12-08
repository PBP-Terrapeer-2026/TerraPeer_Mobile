import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/journal_entry.dart';

class JournalEventStyle {
  final Color circleBackground;
  final Color cardTint;
  final Color foreground;
  final IconData icon;

  const JournalEventStyle({
    required this.circleBackground,
    required this.cardTint,
    required this.foreground,
    required this.icon,
  });

  static JournalEventStyle of(JournalEntryType type) {
    switch (type) {
      case JournalEntryType.growth:
        return const JournalEventStyle(
          circleBackground: Color(0xFFCFE2CD),
          cardTint: Color(0xFFE8F1E6),
          foreground: AppColors.primary,
          icon: Icons.eco_outlined,
        );
      case JournalEntryType.flowering:
        return const JournalEventStyle(
          circleBackground: Color(0xFFF6DFE0),
          cardTint: Color(0xFFFBF2F2),
          foreground: Color(0xFFA04B56),
          icon: Icons.favorite_border,
        );
      case JournalEntryType.harvest:
        return const JournalEventStyle(
          circleBackground: Color(0xFFF3E2DA),
          cardTint: Color(0xFFFAF1EC),
          foreground: AppColors.clay,
          icon: Icons.shopping_basket_outlined,
        );
      case JournalEntryType.issue:
        return const JournalEventStyle(
          circleBackground: Color(0xFFF7DEDA),
          cardTint: Color(0xFFFCF0EE),
          foreground: AppColors.danger,
          icon: Icons.warning_amber_rounded,
        );
      case JournalEntryType.general:
        return const JournalEventStyle(
          circleBackground: Color(0xFFE5E9DC),
          cardTint: Color(0xFFF3F5EE),
          foreground: AppColors.ink,
          icon: Icons.edit_outlined,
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

  static String shortDate(DateTime date) {
    return '${date.day} ${_months[date.month - 1]} ${date.year}';
  }

  static String monthYear(DateTime date) {
    return '${_fullMonths[date.month - 1]} ${date.year}';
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
