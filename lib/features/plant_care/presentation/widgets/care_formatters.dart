import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/care_task.dart';

/// Shared calendar comparison helper across Plant Care widgets & provider.
bool isSameCareDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

const List<String> _shortMonths = [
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

const List<String> _fullMonths = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

const List<String> _shortWeekdays = [
  'Sen',
  'Sel',
  'Rab',
  'Kam',
  'Jum',
  'Sab',
  'Min',
];

const List<String> _fullWeekdays = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

String formatCareDate(DateTime date) =>
    '${date.day} ${_shortMonths[date.month - 1]} ${date.year}';

String formatCareShortDate(DateTime date) =>
    '${date.day} ${_shortMonths[date.month - 1]}';

String formatCareShortHeading(DateTime date) =>
    '${_shortWeekdays[date.weekday - 1]}, ${date.day} ${_shortMonths[date.month - 1]}';

String formatCareFullDate(DateTime date) =>
    '${_fullWeekdays[date.weekday - 1]}, ${date.day} ${_fullMonths[date.month - 1]}';

String formatCareEyebrowDate(DateTime date) =>
    formatCareFullDate(date).toUpperCase();

String formatCareTimestamp(DateTime dt) {
  final local = dt.toLocal();
  final hh = local.hour.toString().padLeft(2, '0');
  final mm = local.minute.toString().padLeft(2, '0');
  return '${formatCareDate(local)}, $hh:$mm';
}

/// Pastel icon & surface tokens shared by task cards and the task type selector.
class CareActionVisual {
  final IconData icon;
  final Color background;
  final Color foreground;

  const CareActionVisual({
    required this.icon,
    required this.background,
    required this.foreground,
  });

  factory CareActionVisual.from(String actionType, ColorScheme colors) {
    switch (actionType) {
      case CareActionTypes.watering:
        return const CareActionVisual(
          icon: Icons.water_drop_outlined,
          background: Color(0xFFE5EFF6),
          foreground: Color(0xFF367093),
        );
      case CareActionTypes.fertilizing:
        return const CareActionVisual(
          icon: Icons.science_outlined,
          background: Color(0xFFF5E5DF),
          foreground: AppColors.clay,
        );
      case CareActionTypes.pruning:
        return const CareActionVisual(
          icon: Icons.content_cut_outlined,
          background: Color(0xFFE6EFE4),
          foreground: AppColors.primary,
        );
      case CareActionTypes.inspection:
        return const CareActionVisual(
          icon: Icons.visibility_outlined,
          background: Color(0xFFF5ECD8),
          foreground: AppColors.warn,
        );
      case CareActionTypes.repotting:
        return const CareActionVisual(
          icon: Icons.yard_outlined,
          background: Color(0xFFECECD8),
          foreground: Color(0xFF4D6B45),
        );
      default:
        return CareActionVisual(
          icon: Icons.spa_outlined,
          background: AppColors.paper,
          foreground: colors.primary,
        );
    }
  }
}
