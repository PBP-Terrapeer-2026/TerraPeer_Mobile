import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/datasources/garden_planning_remote_data_source.dart';
import '../../data/models/garden_planning_models.dart';
import '../widgets/garden_planning_form.dart';
import '../widgets/plant_finder_section.dart';

/// Garden Planning screen backed by the mobile DRF API.
class GardenPlanningMain extends StatefulWidget {
  const GardenPlanningMain({super.key});

  @override
  State<GardenPlanningMain> createState() => _GardenPlanningMainState();
}

class _GardenPlanningMainState extends State<GardenPlanningMain> {
  final List<GardenPlanDraft> _plans = [];
  final List<PotModel> _pots = [];
  GardenPlanningRemoteDataSource? _dataSource;
  bool _loading = true;
  String? _loadError;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_dataSource != null) return;
    _dataSource = GardenPlanningRemoteDataSource(context.read<ApiClient>());
    _loadGardenData();
  }

  Future<void> _loadGardenData() async {
    if (mounted && !_loading) {
      setState(() {
        _loading = true;
        _loadError = null;
      });
    }
    try {
      final plans = await _dataSource!.getPlans();
      if (mounted) {
        setState(
          () => _plans
            ..clear()
            ..addAll(plans.map(GardenPlanDraft.fromModel)),
        );
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _loadError = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _loadError = 'Could not load your garden plans.');
      }
    }

    try {
      final pots = await _dataSource!.getPots();
      if (mounted) {
        setState(
          () => _pots
            ..clear()
            ..addAll(pots),
        );
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _loadError ??= error.message);
    } catch (_) {
      if (mounted) setState(() => _loadError ??= 'Could not load your pots.');
    }

    if (mounted) {
      setState(() => _loading = false);
    }
  }

  void _showError(Object error) {
    final message = error is ApiException
        ? error.message
        : 'Something went wrong. Please try again.';
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _createPlan() async {
    final plan = await showGardenPlanningForm(context);
    if (plan == null || !mounted) return;
    try {
      final saved = await _dataSource!.createPlan(plan.toWriteModel());
      if (mounted) {
        setState(() => _plans.insert(0, GardenPlanDraft.fromModel(saved)));
      }
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  Future<void> _editPlan(int index) async {
    final updated = await showGardenPlanningForm(
      context,
      plan: _plans[index],
      onDelete: () => _deletePlan(index),
    );
    if (updated == null || !mounted) return;
    try {
      final saved = updated.id == null
          ? await _dataSource!.createPlan(updated.toWriteModel())
          : await _dataSource!.updatePlan(updated.id!, updated.toWriteModel());
      if (mounted) {
        setState(() => _plans[index] = GardenPlanDraft.fromModel(saved));
      }
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  Future<void> _deletePlan(int index) async {
    final plan = _plans[index];
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete garden plan?'),
        content: Text(
          '"${plan.name}" will be permanently deleted, including its plants.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || plan.id == null) return;

    try {
      await _dataSource!.deletePlan(plan.id!);
      if (!mounted) return;
      setState(() => _plans.removeAt(index));
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('"${plan.name}" deleted.')));
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  Future<void> _addPot() async {
    final pot = await showGardenPotForm(context);
    if (pot == null || !mounted) return;
    try {
      final saved = await _dataSource!.createPot(pot);
      if (mounted) setState(() => _pots.insert(0, saved));
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ready = _plans.where((plan) => plan.readyToPlant).length;
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          sliver: SliverList.list(
            children: [
              _HeroCard(onCreate: _createPlan),
              if (_loading) ...[
                const SizedBox(height: 12),
                const LinearProgressIndicator(),
              ],
              if (_loadError != null) ...[
                const SizedBox(height: 12),
                _LoadErrorBanner(
                  message: _loadError!,
                  onRetry: _loadGardenData,
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _MetricCard(
                      label: 'Garden plans',
                      value: '${_plans.length}',
                      icon: Icons.spa_outlined,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _MetricCard(
                      label: 'Ready to plant',
                      value: '$ready',
                      icon: Icons.check_circle_outline,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              PlantFinderSection(plans: _plans, pots: _pots),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'My Plans',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _createPlan,
                    icon: const Icon(Icons.add, size: 19),
                    label: const Text('New plan'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_plans.isEmpty)
                _EmptyPlansCard(onCreate: _createPlan)
              else
                ..._plans.asMap().entries.map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _PlanCard(
                      plan: entry.value,
                      onEdit: () => _editPlan(entry.key),
                      onView: () => context.push(
                        AppRoutes.gardenPlanDetail(entry.value.id!),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'My pots',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _addPot,
                    icon: const Icon(Icons.add, size: 19),
                    label: const Text('Add pot'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_pots.isEmpty)
                _EmptyPotsCard(onAdd: _addPot)
              else
                ..._pots.map(
                  (pot) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _PotCard(pot: pot),
                  ),
                ),
              const SizedBox(height: 10),
              const _PlanningTip(),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeroCard extends StatelessWidget {
  final VoidCallback onCreate;
  const _HeroCard({required this.onCreate});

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
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .14),
            borderRadius: BorderRadius.circular(30),
          ),
          child: const Text(
            'GROW WITH A PLAN',
            style: TextStyle(
              color: AppColors.onPrimary,
              fontSize: 10,
              letterSpacing: 1.1,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Make room for\nsomething green.',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: AppColors.onPrimary,
            height: 1.12,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 9),
        Text(
          'Plan a garden that fits your space and your everyday life.',
          style: TextStyle(
            color: AppColors.onPrimary.withValues(alpha: .82),
            height: 1.45,
          ),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: onCreate,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.onPrimary,
            foregroundColor: AppColors.primary,
          ),
          icon: const Icon(Icons.add),
          label: const Text('Create garden plan'),
        ),
      ],
    ),
  );
}

class _MetricCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.line),
    ),
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFFEAF0E4),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: AppColors.primary, size: 21),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.muted),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _EmptyPlansCard extends StatelessWidget {
  final VoidCallback onCreate;
  const _EmptyPlansCard({required this.onCreate});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.line),
    ),
    child: Column(
      children: [
        const Icon(Icons.yard_outlined, size: 34, color: AppColors.primary),
        const SizedBox(height: 10),
        Text(
          'Start with a garden plan',
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          'Choose a name and city for your growing space.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: AppColors.muted, height: 1.4),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: onCreate,
          icon: const Icon(Icons.add),
          label: const Text('Create a plan'),
        ),
      ],
    ),
  );
}

class _PlanCard extends StatelessWidget {
  final GardenPlanDraft plan;
  final VoidCallback onEdit;
  final VoidCallback onView;
  const _PlanCard({
    required this.plan,
    required this.onEdit,
    required this.onView,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(17),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFFE9E7D1),
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Icon(
                Icons.eco_outlined,
                color: AppColors.primary,
                size: 25,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    plan.name,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(
                        Icons.place_outlined,
                        size: 15,
                        color: AppColors.muted,
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          plan.location,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.muted),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onEdit,
              tooltip: 'Edit plan',
              icon: const Icon(Icons.edit_outlined, size: 20),
            ),
          ],
        ),
        const SizedBox(height: 15),
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: plan.readyToPlant ? AppColors.moss : AppColors.sun,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 7),
            Text(
              switch (plan.status) {
                'ready' => 'Ready to plant',
                'planted' => 'Planted',
                _ => 'In progress',
              },
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: AppColors.ink, fontWeight: FontWeight.w600),
            ),
            const Spacer(),
            Text(
              'Garden plan',
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: AppColors.muted),
            ),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: onView,
            icon: const Icon(Icons.arrow_forward),
            label: const Text('View plan and plants'),
          ),
        ),
      ],
    ),
  );
}

class _PlanningTip extends StatelessWidget {
  const _PlanningTip();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(17),
    decoration: BoxDecoration(
      color: const Color(0xFFE9EEE3),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.lightbulb_outline, color: AppColors.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'A little sunlight goes a long way',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                'Note how much sun your space gets before choosing plants.',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.muted, height: 1.4),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _EmptyPotsCard extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyPotsCard({required this.onAdd});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.line),
    ),
    child: Row(
      children: [
        const Icon(
          Icons.local_florist_outlined,
          color: AppColors.primary,
          size: 30,
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'No pots yet',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 3),
              Text(
                'Add your containers to plan your growing space.',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.muted),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: onAdd,
          tooltip: 'Add pot',
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
    ),
  );
}

class _PotCard extends StatelessWidget {
  final PotModel pot;
  const _PotCard({required this.pot});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.line),
    ),
    child: Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFFE9EEE3),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.yard_outlined, color: AppColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                pot.name,
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                '${pot.sizeCm} cm · ${pot.material}',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.muted),
              ),
            ],
          ),
        ),
        Icon(
          pot.drainage ? Icons.water_drop_outlined : Icons.water_drop,
          color: pot.drainage ? AppColors.primary : AppColors.muted,
          size: 19,
        ),
      ],
    ),
  );
}

class _LoadErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _LoadErrorBanner({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFF8E8E2),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        const Icon(Icons.cloud_off_outlined, color: AppColors.danger),
        const SizedBox(width: 10),
        Expanded(
          child: Text(message, style: Theme.of(context).textTheme.bodySmall),
        ),
        TextButton(onPressed: onRetry, child: const Text('Retry')),
      ],
    ),
  );
}
