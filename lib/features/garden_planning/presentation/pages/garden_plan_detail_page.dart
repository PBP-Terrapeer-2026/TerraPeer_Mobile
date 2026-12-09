import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/datasources/garden_planning_remote_data_source.dart';
import '../../data/models/garden_planning_models.dart';
import '../widgets/garden_planning_form.dart';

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
  List<PotModel> _pots = [];
  Set<String> _checkedTasks = {};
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
        _source!.getPots(),
      ]);
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _plan = results[0] as GardenPlanModel;
        _items = results[1] as List<GardenPlanItemModel>;
        _pots = results[2] as List<PotModel>;
        _checkedTasks = (prefs.getStringList(_checklistKey) ?? []).toSet();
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

  String get _checklistKey => 'garden_plan_checklist_${widget.planId}';

  Future<void> _updateItem(
    GardenPlanItemModel oldItem,
    Map<String, dynamic> changes,
  ) async {
    try {
      final updated = await _source!.updatePlanItem(
        planId: widget.planId,
        itemId: oldItem.id,
        changes: changes,
      );
      if (mounted) {
        setState(() {
          final index = _items.indexWhere((item) => item.id == oldItem.id);
          if (index >= 0) _items[index] = updated;
        });
      }
    } catch (error) {
      if (mounted) {
        final message = error is ApiException
            ? error.message
            : 'Could not update this plant.';
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  Future<void> _removeItem(GardenPlanItemModel item) async {
    try {
      await _source!.deletePlanItem(planId: widget.planId, itemId: item.id);
      if (mounted) setState(() => _items.removeWhere((e) => e.id == item.id));
    } catch (error) {
      if (mounted) {
        final message = error is ApiException
            ? error.message
            : 'Could not remove this plant.';
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  Future<void> _addPot() async {
    final pot = await showGardenPotForm(context);
    if (pot == null || !mounted) return;
    try {
      final saved = await _source!.createPot(pot);
      if (mounted) setState(() => _pots.add(saved));
    } catch (error) {
      if (mounted) {
        final message = error is ApiException
            ? error.message
            : 'Could not add this pot.';
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  Future<void> _toggleTask(String key) async {
    setState(() {
      if (!_checkedTasks.add(key)) _checkedTasks.remove(key);
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_checklistKey, _checkedTasks.toList());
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
                  TextButton.icon(
                    onPressed: _addPot,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add pot'),
                  ),
                ],
              ),
              Text(
                '${_items.length} ${_items.length == 1 ? 'plant' : 'plants'} · assign pots, quantities, and notes below.',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.muted),
              ),
              const SizedBox(height: 12),
              if (_items.isEmpty)
                const _EmptyPlantsCard()
              else
                ..._items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _PlanPlantCard(
                      item: item,
                      pots: _pots,
                      onPotChanged: (potId) =>
                          _updateItem(item, {'pot': potId}),
                      onQuantityChanged: (quantity) =>
                          _updateItem(item, {'quantity': quantity}),
                      onNoteChanged: (note) =>
                          _updateItem(item, {'note': note}),
                      onRemove: () => _removeItem(item),
                    ),
                  ),
                ),
              const SizedBox(height: 18),
              _ShoppingChecklist(
                items: _items,
                checked: _checkedTasks,
                onToggle: _toggleTask,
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
  final List<PotModel> pots;
  final ValueChanged<int?> onPotChanged;
  final ValueChanged<int> onQuantityChanged;
  final ValueChanged<String> onNoteChanged;
  final VoidCallback onRemove;

  const _PlanPlantCard({
    required this.item,
    required this.pots,
    required this.onPotChanged,
    required this.onQuantityChanged,
    required this.onNoteChanged,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.plantName,
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          item.plantDescription.isEmpty
              ? 'Plant description is not available.'
              : _firstSentence(item.plantDescription),
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.muted),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<int?>(
                initialValue:
                    item.pot != null && pots.any((pot) => pot.id == item.pot)
                    ? item.pot
                    : null,
                decoration: const InputDecoration(labelText: 'Pot'),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('No pot'),
                  ),
                  ...pots
                      .where((pot) => pot.id != null)
                      .map(
                        (pot) => DropdownMenuItem<int?>(
                          value: pot.id,
                          child: Text('${pot.name} · ${pot.sizeCm} cm'),
                        ),
                      ),
                ],
                onChanged: onPotChanged,
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 86,
              child: TextFormField(
                key: ValueKey('quantity-${item.id}-${item.quantity}'),
                initialValue: '${item.quantity}',
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Qty'),
                onFieldSubmitted: (value) {
                  final quantity = int.tryParse(value);
                  if (quantity != null && quantity > 0) {
                    onQuantityChanged(quantity);
                  }
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          key: ValueKey('note-${item.id}-${item.note}'),
          initialValue: item.note,
          maxLength: 200,
          decoration: const InputDecoration(hintText: 'Note (optional)'),
          onFieldSubmitted: onNoteChanged,
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: onRemove,
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            icon: const Icon(Icons.delete_outline, size: 18),
            label: const Text('Remove'),
          ),
        ),
      ],
    ),
  );
}

class _ShoppingChecklist extends StatelessWidget {
  final List<GardenPlanItemModel> items;
  final Set<String> checked;
  final ValueChanged<String> onToggle;

  const _ShoppingChecklist({
    required this.items,
    required this.checked,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) => Container(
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
          'Shopping checklist',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          'Checklist saved on this device.',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.muted),
        ),
        const SizedBox(height: 10),
        for (final item in items)
          for (final task in [
            'Seeds or seedlings',
            if (item.pot == null) 'Prepare a pot',
          ])
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: checked.contains('${item.id}:$task'),
              title: Text('$task: ${item.plantName}'),
              controlAffinity: ListTileControlAffinity.leading,
              onChanged: (_) => onToggle('${item.id}:$task'),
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

String _firstSentence(String description) {
  final period = description.indexOf('.');
  return period < 0
      ? description.trim()
      : description.substring(0, period + 1).trim();
}
