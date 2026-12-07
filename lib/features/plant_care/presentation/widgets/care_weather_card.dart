import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/care_plant.dart';
import '../../domain/entities/care_weather.dart';

class CareWeatherCard extends StatelessWidget {
  final CarePlant plant;
  final CareWeather? weather;
  final List<CareSpace> spaces;
  final DateTime? selectedDate;
  final bool isLoading;
  final String? errorMessage;
  final bool unavailableOnServer;
  final VoidCallback onRetry;
  final Future<void> Function(int? spaceId) onSelectSpace;

  const CareWeatherCard({
    super.key,
    required this.plant,
    required this.weather,
    required this.spaces,
    this.selectedDate,
    required this.isLoading,
    required this.errorMessage,
    required this.unavailableOnServer,
    required this.onRetry,
    required this.onSelectSpace,
  });

  @override
  Widget build(BuildContext context) {
    if (unavailableOnServer) {
      return const SizedBox.shrink();
    }

    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final space = weather?.space;

    final Color bannerBackground = Color.alphaBlend(
      colors.primary.withValues(alpha: 0.08),
      AppColors.surface,
    );

    if (isLoading) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: bannerBackground,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 12),
            Text(
              'Memuat prakiraan cuaca ${plant.name}...',
              style: textTheme.bodySmall?.copyWith(color: AppColors.ink),
            ),
          ],
        ),
      );
    }

    if (errorMessage != null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: colors.error.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(Icons.cloud_off_outlined, size: 18, color: colors.error),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                errorMessage!,
                style: textTheme.bodySmall?.copyWith(color: colors.error),
              ),
            ),
            TextButton(
              onPressed: onRetry,
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      );
    }

    if (weather == null || !weather!.hasLocation || space == null) {
      return InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: spaces.isEmpty ? null : () => _openSpacePicker(context, null),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: bannerBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 20,
                color: colors.primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  spaces.isEmpty
                      ? 'Belum ada lokasi cuaca (${plant.name}). Buat ruang tanam di Garden Setup.'
                      : 'Atur lokasi cuaca untuk ${plant.name} agar prakiraan harian tampil.',
                  style: textTheme.bodySmall?.copyWith(color: AppColors.ink),
                ),
              ),
              if (spaces.isNotEmpty) ...[
                const SizedBox(width: 8),
                Text(
                  'Atur',
                  style: textTheme.labelMedium?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    final CareWeatherDay? day = _matchingDay(weather!.days);
    final bool rainy = (day?.rain ?? 0) >= 50;
    final String headline = day == null
        ? '${space.name} (${space.locationLabel}).'
        : (rainy
            ? 'Peluang hujan ${day.rain}%. '
            : '${day.label} · ${day.low ?? '-'}°–${day.high ?? '-'}°C. ');
    final String detailText = day == null
        ? 'Ketuk untuk lihat detail lokasi.'
        : (rainy
            ? 'Penyiraman luar ruangan untuk ${plant.name} mungkin belum diperlukan.'
            : '${space.name} · Peluang hujan ${day.rain ?? 0}%.');

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => _openForecastSheet(context, space),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: bannerBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.primary.withValues(alpha: 0.14)),
        ),
        child: Row(
          children: [
            Icon(
              day == null
                  ? Icons.wb_cloudy_outlined
                  : _iconFor(day.icon),
              size: 20,
              color: AppColors.ink,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text.rich(
                TextSpan(
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.ink,
                    height: 1.35,
                  ),
                  children: [
                    TextSpan(
                      text: headline,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    TextSpan(text: detailText),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right, size: 18, color: AppColors.muted),
          ],
        ),
      ),
    );
  }

  CareWeatherDay? _matchingDay(List<CareWeatherDay> days) {
    if (days.isEmpty) return null;
    if (selectedDate != null) {
      for (final d in days) {
        if (d.date.year == selectedDate!.year &&
            d.date.month == selectedDate!.month &&
            d.date.day == selectedDate!.day) {
          return d;
        }
      }
    }
    return days.first;
  }

  Future<void> _openForecastSheet(
    BuildContext context,
    CareSpace currentSpace,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        final textTheme = Theme.of(sheetContext).textTheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Prakiraan Cuaca · ${plant.name}',
                            style: textTheme.titleLarge,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${currentSpace.name} (${currentSpace.locationLabel})',
                            style: textTheme.bodySmall
                                ?.copyWith(color: AppColors.muted),
                          ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        _openSpacePicker(context, currentSpace.id);
                      },
                      icon: const Icon(Icons.edit_location_alt_outlined, size: 18),
                      label: const Text('Ubah lokasi'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (weather!.days.isEmpty)
                  Text(
                    'Data prakiraan belum tersedia.',
                    style:
                        textTheme.bodyMedium?.copyWith(color: AppColors.muted),
                  )
                else
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (var i = 0; i < weather!.days.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          _ForecastDayChip(day: weather!.days[i]),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openSpacePicker(BuildContext context, int? currentSpaceId) async {
    final chosen = await showModalBottomSheet<int?>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Lokasi Cuaca untuk ${plant.name}',
                  style: Theme.of(sheetContext).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                if (currentSpaceId != null)
                  ListTile(
                    leading: const Icon(Icons.location_off_outlined),
                    title: const Text('Kosongkan lokasi'),
                    onTap: () => Navigator.pop(sheetContext, -1),
                  ),
                for (final s in spaces)
                  ListTile(
                    leading: Icon(
                      s.id == currentSpaceId
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: s.id == currentSpaceId
                          ? Theme.of(sheetContext).colorScheme.primary
                          : null,
                    ),
                    title: Text(s.name),
                    subtitle: Text(s.locationLabel),
                    onTap: () => Navigator.pop(sheetContext, s.id),
                  ),
              ],
            ),
          ),
        );
      },
    );

    if (chosen == null) return;
    await onSelectSpace(chosen == -1 ? null : chosen);
  }

  static IconData _iconFor(String icon) {
    switch (icon) {
      case 'sun':
        return Icons.wb_sunny_outlined;
      case 'cloudsun':
        return Icons.wb_cloudy_outlined;
      case 'rain':
        return Icons.umbrella_outlined;
      default:
        return Icons.cloud_outlined;
    }
  }
}

class _ForecastDayChip extends StatelessWidget {
  final CareWeatherDay day;

  const _ForecastDayChip({required this.day});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      width: 132,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                CareWeatherCard._iconFor(day.icon),
                size: 18,
                color: _colorFor(day.icon),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _shortDate(day.date),
                  style: textTheme.labelMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            day.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          Text(
            '${day.low ?? '-'}° – ${day.high ?? '-'}°C',
            style: textTheme.labelLarge,
          ),
          if (day.rain != null)
            Text(
              'Hujan ${day.rain}%${day.mm != null ? ' (${day.mm} mm)' : ''}',
              style: textTheme.labelSmall?.copyWith(color: AppColors.muted),
            ),
        ],
      ),
    );
  }

  static Color _colorFor(String icon) {
    switch (icon) {
      case 'sun':
        return AppColors.sun;
      case 'rain':
        return AppColors.primary;
      default:
        return AppColors.muted;
    }
  }

  static String _shortDate(DateTime date) {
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
    return '${date.day} ${months[date.month - 1]}';
  }
}
