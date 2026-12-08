import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/datasources/garden_planning_remote_data_source.dart';
import '../../data/models/garden_planning_models.dart';

class GardenPlanDetailPage extends StatefulWidget {
  final int planId;

  const GardenPlanDetailPage({super.key, required this.planId});

  @override
  State<GardenPlanDetailPage> createState() => _GardenPlanDetailPageState();
}

class _GardenPlanDetailPageState extends State<GardenPlanDetailPage> {
  GardenPlanningRemoteDataSource? _source;
  GardenPlanModel? _plan;
  List<GardenPlanItemModel> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _source ??= GardenPlanningRemoteDataSource(context.read<ApiClient>());
    if (_loading && _plan == null && _error == null) _load();
  }

  Future<void> _load() async {
    if (!_loading) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final results = await Future.wait([
        _source!.getPlan(widget.planId),
        _source!.getPlanItems(widget.planId),
      ]);
      if (!mounted) return;
      setState(() {
        _plan = results[0] as GardenPlanModel;
        _items = results[1] as List<GardenPlanItemModel>;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load this garden plan.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => CustomScrollView(
    physics: const AlwaysScrollableScrollPhysics(),
    slivers: [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
        sliver: SliverList.list(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => context.pop(),
                icon: const Icon(Icons.arrow_back),
                label: const Text('Back to Garden Planning'),
              ),
            ),
            if (_loading) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
            ],
            if (_error != null) ...[
              const SizedBox(height: 14),
              _ErrorCard(message: _error!, onRetry: _load),
            ],
            if (_plan case final plan?) ...[
              _PlanOverview(plan: plan, itemCount: _items.length),
              const SizedBox(height: 18),
              _PlanDetails(plan: plan),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Plants in this plan',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    '${_items.length} ${_items.length == 1 ? 'plant' : 'plants'}',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppColors.muted),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_items.isEmpty)
                const _EmptyPlantsCard()
              else
                ..._items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _PlanPlantCard(item: item),
                  ),
                ),
            ],
          ],
        ),
      ),
    ],
  );
}

class _PlanOverview extends StatelessWidget {
  final GardenPlanModel plan;
  final int itemCount;

  const _PlanOverview({required this.plan, required this.itemCount});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: AppColors.primary,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'GARDEN PLAN',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: AppColors.onPrimary.withValues(alpha: .78),
            letterSpacing: 1.1,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 9),
        Text(
          plan.name,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: AppColors.onPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Icon(
              Icons.place_outlined,
              color: AppColors.onPrimary,
              size: 18,
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                plan.locationName.isEmpty
                    ? 'Location not set'
                    : plan.locationName,
                style: const TextStyle(color: AppColors.onPrimary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _OverviewChip(_statusLabel(plan.status)),
            _OverviewChip('$itemCount ${itemCount == 1 ? 'plant' : 'plants'}'),
            if (plan.isDraft) const _OverviewChip('Draft'),
          ],
        ),
      ],
    ),
  );
}

class _OverviewChip extends StatelessWidget {
  final String label;
  const _OverviewChip(this.label);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .14),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: AppColors.onPrimary,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class _PlanDetails extends StatelessWidget {
  final GardenPlanModel plan;
  const _PlanDetails({required this.plan});

  @override
  Widget build(BuildContext context) {
    final profile = plan.environmentProfile;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Plan details',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          _DetailRow('Latitude', plan.latitude.toStringAsFixed(4)),
          _DetailRow('Longitude', plan.longitude.toStringAsFixed(4)),
          if (plan.createdAt != null)
            _DetailRow('Created', _formatDate(plan.createdAt!)),
          if (profile.isNotEmpty) ...[
            Divider(color: AppColors.line.withValues(alpha: .8), height: 20),
            Text(
              'Environment profile',
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            for (final entry in profile.entries)
              _DetailRow(_profileLabel(entry.key), entry.value.toString()),
          ],
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  const _DetailRow(this.label, this.value);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(label, style: TextStyle(color: AppColors.muted)),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              color: AppColors.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}

class _PlanPlantCard extends StatelessWidget {
  final GardenPlanItemModel item;
  const _PlanPlantCard({required this.item});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.line),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFFE9EEE3),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.spa_outlined, color: AppColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.plantName,
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              if (item.potName != null) ...[
                const SizedBox(height: 5),
                Text(
                  'Pot: ${item.potName}',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.muted),
                ),
              ],
              if (item.note.isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(item.note, style: Theme.of(context).textTheme.bodySmall),
              ],
            ],
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFE9EEE3),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '×${item.quantity}',
            style: const TextStyle(
              color: AppColors.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}

class _EmptyPlantsCard extends StatelessWidget {
  const _EmptyPlantsCard();

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.line),
    ),
    child: Column(
      children: [
        const Icon(Icons.spa_outlined, size: 32, color: AppColors.primary),
        const SizedBox(height: 9),
        Text(
          'No plants in this plan yet',
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          'Add plants from the recommendations in Garden Planning.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.muted),
        ),
      ],
    ),
  );
}

class _ErrorCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorCard({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: const Color(0xFFF8E8E2),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        Expanded(child: Text(message)),
        TextButton(onPressed: onRetry, child: const Text('Retry')),
      ],
    ),
  );
}

String _statusLabel(String status) => switch (status) {
  'ready' => 'Ready to plant',
  'planted' => 'Planted',
  _ => 'Planning',
};

String _profileLabel(String key) => switch (key) {
  'avg_rain_mm' => 'Average rain (mm)',
  'avg_temp_c' => 'Temperature (°C)',
  'avg_radiation' => 'Radiation',
  'avg_humidity' => 'Humidity (%)',
  _ => key,
};

String _formatDate(DateTime value) {
  final local = value.toLocal();
  return '${local.day.toString().padLeft(2, '0')}/'
      '${local.month.toString().padLeft(2, '0')}/${local.year}';
}
