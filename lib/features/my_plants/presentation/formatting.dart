/// Indonesian date text without pulling in `intl` for a handful of strings.
const _months = [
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

/// `9 Des 2026`
String formatDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

/// `Hari ke-12`
String dayLabel(int day) => 'Hari ke-$day';

/// `12 hari`
String daysLabel(int days) => '$days hari';

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
