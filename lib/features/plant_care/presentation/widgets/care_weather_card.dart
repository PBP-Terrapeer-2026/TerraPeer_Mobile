import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/care_plant.dart';
import '../../domain/entities/care_weather.dart';
import 'care_formatters.dart';

class CareWeatherCard extends StatelessWidget {
  final CarePlant plant;
  final CareWeather? weather;
  final List<CareSpace> spaces;
  final DateTime? selectedDate;
  final int affectedTaskCount;
  final int? snoozeTaskCount;
  final int? heatTaskCount;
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
    this.affectedTaskCount = 0,
    this.snoozeTaskCount,
    this.heatTaskCount,
    required this.isLoading,
    required this.errorMessage,
    required this.unavailableOnServer,
    required this.onRetry,
    required this.onSelectSpace,
  });

  @override
  Widget build(BuildContext context) {
    // Sembunyikan kartu cuaca dengan aman jika endpoint cuaca belum aktif di server (404).
    if (unavailableOnServer) {
      return const SizedBox.shrink();
    }

    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final space = weather?.space;

    final Color neutralBanner = Color.alphaBlend(
      colors.primary.withValues(alpha: 0.08),
      AppColors.surface,
    );

    if (isLoading) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: neutralBanner,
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
            Expanded(
              child: Text(
                'Memuat prakiraan cuaca ${plant.name}...',
                style: textTheme.bodySmall?.copyWith(color: AppColors.ink),
              ),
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
            TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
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
            color: neutralBanner,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            children: [
              Icon(Icons.location_on_outlined, size: 20, color: colors.primary),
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
    final bool hot = !rainy && (day?.high ?? 0) >= 32;
    final int snoozeCount = snoozeTaskCount ?? affectedTaskCount;
    final int heatCount = heatTaskCount ?? affectedTaskCount;
    final palette = _WeatherPalette.from(day, DateTime.now());
    final String summaryText = day == null
        ? '${space.name} (${space.locationLabel}) · Ketuk untuk detail.'
        : (rainy
              ? 'Peluang hujan ${day.rain}% · Penyiraman luar mungkin belum perlu.'
              : '${day.label} · ${day.low ?? '-'}°–${day.high ?? '-'}°C · ${space.name} · Hujan ${day.rain ?? 0}%');
    // Pill sorotan kondisi cuaca di dalam banner agar fitur penyesuaian jadwal langsung terlihat pengguna.
    final String? highlightText = rainy
        ? (snoozeCount > 0
              ? 'Saran cuaca · $snoozeCount tugas disarankan ditunda'
              : 'Saran: Penyiraman luar mungkin belum perlu')
        : (hot
              ? (heatCount > 0
                    ? 'Saran panas · $heatCount tugas sebaiknya pagi/sore'
                    : 'Saran: Suhu terik ${day!.high}°C, siram pagi/sore')
              : null);

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 240),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: _HoverableWeatherBanner(
        key: ValueKey(
          '${weather?.state}-${day?.icon}-${day?.rain}-${day?.high}-${plant.id}',
        ),
        palette: palette,
        onTap: () => _openForecastSheet(context, space),
        child: Row(
          children: [
            Icon(palette.icon, size: 20, color: palette.iconColor),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Prakiraan Cuaca · ${plant.name}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelLarge?.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    summaryText,
                    style: textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF415B52),
                      fontWeight: FontWeight.w400,
                      height: 1.35,
                    ),
                  ),
                  if (highlightText != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: rainy
                              ? const Color(0xFFBBD3E4)
                              : const Color(0xFFE5D2A3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            rainy
                                ? Icons.water_drop_outlined
                                : Icons.wb_sunny_outlined,
                            size: 13,
                            color: rainy
                                ? const Color(0xFF235270)
                                : AppColors.warn,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              highlightText,
                              style: textTheme.labelSmall?.copyWith(
                                color: rainy
                                    ? const Color(0xFF235270)
                                    : AppColors.warn,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right, size: 18, color: Color(0xFF415B52)),
          ],
        ),
      ),
    );
  }

  CareWeatherDay? _matchingDay(List<CareWeatherDay> days) {
    if (days.isEmpty) return null;
    if (selectedDate != null) {
      for (final d in days) {
        if (isSameCareDay(d.date, selectedDate!)) {
          return d;
        }
      }
      // Jangan tampilkan prakiraan hari lain bila tanggal terpilih di luar jendela data cuaca.
      return null;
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
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        _openSpacePicker(context, currentSpace.id);
                      },
                      icon: const Icon(
                        Icons.edit_location_alt_outlined,
                        size: 18,
                      ),
                      label: const Text('Ubah lokasi'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (weather!.days.isEmpty)
                  Text(
                    'Data prakiraan belum tersedia.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.muted,
                    ),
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

  Future<void> _openSpacePicker(
    BuildContext context,
    int? currentSpaceId,
  ) async {
    final chosen = await showModalBottomSheet<int?>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.65,
            ),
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
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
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
                  ),
                ],
              ),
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

class _HoverableWeatherBanner extends StatefulWidget {
  final _WeatherPalette palette;
  final VoidCallback onTap;
  final Widget child;

  const _HoverableWeatherBanner({
    super.key,
    required this.palette,
    required this.onTap,
    required this.child,
  });

  @override
  State<_HoverableWeatherBanner> createState() =>
      _HoverableWeatherBannerState();
}

class _HoverableWeatherBannerState extends State<_HoverableWeatherBanner> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final scale = _pressed ? 0.985 : (_hovered ? 1.01 : 1.0);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: scale,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onHighlightChanged: (active) => setState(() => _pressed = active),
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: widget.palette.colors,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _hovered
                    ? AppColors.primary.withValues(alpha: 0.35)
                    : widget.palette.border,
              ),
              boxShadow: _hovered
                  ? [
                      BoxShadow(
                        color: AppColors.ink.withValues(alpha: 0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : const [],
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class _WeatherPalette {
  final List<Color> colors;
  final Color border;
  final IconData icon;
  final Color iconColor;

  const _WeatherPalette({
    required this.colors,
    required this.border,
    required this.icon,
    required this.iconColor,
  });

  // Memilih salah satu dari 4 gradasi pastel sesuai cuaca & waktu (Hujan, Cerah Malam, Cerah Siang, Mendung).
  factory _WeatherPalette.from(CareWeatherDay? day, DateTime now) {
    final bool isRain =
        day != null && (day.icon == 'rain' || (day.rain ?? 0) >= 50);
    if (isRain) {
      return const _WeatherPalette(
        colors: [Color(0xFFD8E7F2), Color(0xFFEFF5FA)],
        border: Color(0xFFCBDCE8),
        icon: Icons.umbrella_outlined,
        iconColor: AppColors.ink,
      );
    }

    if (day != null && day.icon == 'sun') {
      final bool isNight =
          isSameCareDay(day.date, now) && (now.hour < 6 || now.hour >= 18);
      if (isNight) {
        return const _WeatherPalette(
          colors: [Color(0xFFD2E0F0), Color(0xFFF2F6FB)],
          border: Color(0xFFC6D4E5),
          icon: Icons.nightlight_outlined,
          iconColor: AppColors.ink,
        );
      }
      return const _WeatherPalette(
        colors: [Color(0xFFDAEBF7), Color(0xFFEEF4E8), Color(0xFFFBF0CF)],
        border: Color(0xFFD9E0C8),
        icon: Icons.wb_sunny_outlined,
        iconColor: AppColors.warn,
      );
    }

    return _WeatherPalette(
      colors: const [Color(0xFFE2E7E9), Color(0xFFF8F7F2)],
      border: const Color(0xFFD5DBD8),
      icon: day?.icon == 'cloudsun'
          ? Icons.wb_cloudy_outlined
          : Icons.cloud_outlined,
      iconColor: const Color(0xFF3D524A),
    );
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
                  formatCareShortDate(day.date),
                  style: textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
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
}
