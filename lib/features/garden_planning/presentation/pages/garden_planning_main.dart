import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../widgets/garden_planning_form.dart';
import '../widgets/plant_finder_section.dart';

/// Garden Planning's UI-first home screen. Garden plans are held in page state
/// until the mobile data integration is added.
class GardenPlanningMain extends StatefulWidget {
  const GardenPlanningMain({super.key});

  @override
  State<GardenPlanningMain> createState() => _GardenPlanningMainState();
}

class _GardenPlanningMainState extends State<GardenPlanningMain> {
  final List<GardenPlanDraft> _plans = [];

  Future<void> _createPlan() async {
    final plan = await showGardenPlanningForm(context);
    if (plan != null && mounted) setState(() => _plans.add(plan));
  }

  Future<void> _editPlan(int index) async {
    final updated = await showGardenPlanningForm(context, plan: _plans[index]);
    if (updated != null && mounted) setState(() => _plans[index] = updated);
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
              const PlantFinderSection(),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Your plans',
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
                    ),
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
  const _PlanCard({required this.plan, required this.onEdit});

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
              plan.readyToPlant ? 'Ready to plant' : 'In progress',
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
