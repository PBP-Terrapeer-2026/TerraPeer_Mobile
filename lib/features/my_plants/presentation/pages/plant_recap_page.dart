import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/authenticated_image.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/plant.dart';
import '../../domain/entities/plant_recap.dart';
import '../../domain/repositories/my_plants_repository.dart';
import '../formatting.dart';
import '../my_plants_routes.dart';

/// Growing recap: how long each stage took, photos per stage, and how
/// healthy the check-ins were. Same numbers as the website's recap page.
class PlantRecapPage extends StatefulWidget {
  final int plantId;

  const PlantRecapPage({super.key, required this.plantId});

  @override
  State<PlantRecapPage> createState() => _PlantRecapPageState();
}

class _PlantRecapPageState extends State<PlantRecapPage> {
  late Future<PlantRecap> _recap = _fetch();

  Future<PlantRecap> _fetch() =>
      context.read<MyPlantsRepository>().fetchRecap(widget.plantId);

  void _retry() => setState(() => _recap = _fetch());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: MyPlantsBackButton(
          fallback: AppRoutes.myPlantDetail(widget.plantId),
        ),
        title: const Text('Rekap pertumbuhan'),
      ),
      body: FutureBuilder<PlantRecap>(
        future: _recap,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            final error = snapshot.error;
            return ErrorView(
              message: error is ApiException
                  ? error.message
                  : 'Rekap gagal dimuat.',
              onRetry: _retry,
            );
          }
          final recap = snapshot.data;
          if (recap == null) {
            return const LoadingView(message: 'Menyusun rekap...');
          }
          return _RecapView(recap: recap);
        },
      ),
    );
  }
}

class _RecapView extends StatelessWidget {
  final PlantRecap recap;

  const _RecapView({required this.recap});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final plant = recap.plant;
    final longest = recap.longestStage;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Text(plant.name, style: textTheme.headlineSmall),
        Text(
          recap.finished
              ? 'Selesai setelah ${daysLabel(recap.totalDays)}'
              : 'Sudah ${daysLabel(recap.totalDays)} tumbuh, masih berjalan',
          style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _Fact(
              label: 'Tahap dicapai',
              value: '${recap.stagesReached}/${GrowthStage.values.length}',
            ),
            _Fact(label: 'Foto', value: '${recap.photoCount}'),
            _Fact(label: 'Check-in', value: '${recap.checkInTotal}'),
            if (recap.healthyPercent != null)
              _Fact(label: 'Sehat', value: '${recap.healthyPercent}%'),
            if (longest != null)
              _Fact(
                label: 'Tahap terlama',
                value: '${longest.stage.label} (${longest.days} h)',
              ),
          ],
        ),
        if (recap.segments.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text('Lama tiap tahap', style: textTheme.titleMedium),
          const SizedBox(height: 8),
          _StageTimeline(segments: recap.segments),
        ],
        if (recap.firstPhoto != null &&
            recap.lastPhoto != null &&
            recap.firstPhoto!.id != recap.lastPhoto!.id) ...[
          const SizedBox(height: 24),
          Text('Awal vs sekarang', style: textTheme.titleMedium),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final (label, photo) in [
                ('Awal', recap.firstPhoto!),
                ('Terakhir', recap.lastPhoto!),
              ]) ...[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AspectRatio(
                        aspectRatio: 1,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: AuthenticatedImage(url: photo.url),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$label · ${dayLabel(photo.day)}',
                        style: textTheme.labelMedium,
                      ),
                    ],
                  ),
                ),
                if (label == 'Awal') const SizedBox(width: 8),
              ],
            ],
          ),
        ],
        if (recap.conditions.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text('Kondisi dari check-in', style: textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final row in recap.conditions)
            _ConditionBar(row: row, total: recap.checkInTotal),
        ],
        for (final chapter in recap.chapters)
          if (chapter.photos.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(
              '${chapter.stage.label} · mulai ${dayLabel(chapter.day)}',
              style: textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 110,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: chapter.photos.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (context, i) => ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: AuthenticatedImage(
                    url: chapter.photos[i].url,
                    width: 110,
                    height: 110,
                  ),
                ),
              ),
            ),
          ],
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  final String label;
  final String value;

  const _Fact({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: textTheme.titleMedium?.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

/// One bar split by stage, each part as wide as the days it took.
class _StageTimeline extends StatelessWidget {
  static const _colors = [
    AppColors.moss,
    AppColors.sun,
    AppColors.clay,
    AppColors.primary,
    AppColors.muted,
  ];

  final List<StageSegment> segments;

  const _StageTimeline({required this.segments});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 16,
            child: Row(
              children: [
                for (final s in segments)
                  Expanded(
                    flex: s.days < 1 ? 1 : s.days,
                    child: ColoredBox(
                      color: _colors[s.stage.index % _colors.length],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        for (final s in segments)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: _colors[s.stage.index % _colors.length],
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(s.stage.label, style: textTheme.bodyMedium),
                ),
                Text(
                  '${daysLabel(s.days)} · mulai ${formatDate(s.start)}',
                  style: textTheme.bodySmall?.copyWith(color: AppColors.muted),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ConditionBar extends StatelessWidget {
  final ConditionCount row;
  final int total;

  const _ConditionBar({required this.row, required this.total});

  @override
  Widget build(BuildContext context) {
    final share = total == 0 ? 0.0 : row.count / total;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 130,
            child: Text(row.condition.label, overflow: TextOverflow.ellipsis),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: share,
                minHeight: 8,
                backgroundColor: AppColors.line,
                color: row.condition.needsAttention
                    ? AppColors.sun
                    : AppColors.primary,
              ),
            ),
          ),
          SizedBox(
            width: 36,
            child: Text('${row.count}', textAlign: TextAlign.end),
          ),
        ],
      ),
    );
  }
}
