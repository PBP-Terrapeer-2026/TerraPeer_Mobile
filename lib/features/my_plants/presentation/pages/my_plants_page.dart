import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/plant.dart';
import '../../domain/entities/plant_query.dart';
import '../../domain/entities/plant_stats.dart';
import '../providers/my_plants_provider.dart';
import '../widgets/plant_card.dart';

/// My Plants list: stats, search, filters, and bulk delete.
class MyPlantsPage extends StatefulWidget {
  const MyPlantsPage({super.key});

  @override
  State<MyPlantsPage> createState() => _MyPlantsPageState();
}

class _MyPlantsPageState extends State<MyPlantsPage> {
  late final TextEditingController _search;

  @override
  void initState() {
    super.initState();
    final provider = context.read<MyPlantsProvider>();
    _search = TextEditingController(text: provider.query.search);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) provider.ensureLoaded();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _confirmBulkDelete(MyPlantsProvider provider) async {
    final count = provider.selected.length;
    final ok = await _confirm(
      context,
      title: 'Hapus $count tanaman?',
      message: 'Foto dan check-in tanaman ini juga ikut terhapus. Tindakan ini tidak bisa dibatalkan.',
    );
    if (!ok || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await provider.deleteSelected();
      messenger.showSnackBar(
        SnackBar(content: Text('$count tanaman dihapus.')),
      );
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<bool> _confirmDelete(Plant plant) => _confirm(
    context,
    title: 'Hapus ${plant.name}?',
    message: 'Foto dan check-in tanaman ini juga ikut terhapus.',
  );

  Future<void> _delete(MyPlantsProvider provider, Plant plant) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await provider.deletePlant(plant.id);
      messenger.showSnackBar(SnackBar(content: Text('${plant.name} dihapus.')));
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MyPlantsProvider>();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: provider.isSelecting
          ? null
          : FloatingActionButton.extended(
              onPressed: () => context.push(AppRoutes.myPlantsAdd),
              icon: const Icon(Icons.add),
              label: const Text('Tambah tanaman'),
            ),
      body: Column(
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: provider.isSelecting
                ? _SelectionBar(
                    count: provider.selected.length,
                    total: provider.plants.length,
                    onSelectAll: provider.selectAll,
                    onCancel: provider.clearSelection,
                    onDelete: () => _confirmBulkDelete(provider),
                  )
                : const SizedBox.shrink(),
          ),
          Expanded(child: _body(provider)),
        ],
      ),
    );
  }

  Widget _body(MyPlantsProvider provider) {
    switch (provider.state) {
      case LoadState.idle:
      case LoadState.loading:
        return const LoadingView(message: 'Memuat tanaman...');
      case LoadState.error:
        return ErrorView(message: provider.error!, onRetry: provider.refresh);
      case LoadState.ready:
        break;
    }

    final plants = provider.plants;
    return RefreshIndicator(
      onRefresh: provider.refresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _StatsRow(stats: provider.stats),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _search,
                    onChanged: provider.search,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Cari nama atau spesies',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Hapus pencarian',
                              icon: const Icon(Icons.close),
                              onPressed: () {
                                _search.clear();
                                provider.search('');
                              },
                            ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _FilterBar(
                    query: provider.query,
                    onChanged: provider.applyQuery,
                  ),
                  if (provider.error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        provider.error!,
                        style: const TextStyle(color: AppColors.danger),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (plants.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: provider.query.hasFilters
                  ? EmptyView(
                      icon: Icons.filter_alt_off_outlined,
                      message: 'Tidak ada tanaman yang cocok dengan filter.',
                      action: TextButton(
                        onPressed: () {
                          _search.clear();
                          provider.clearFilters();
                        },
                        child: const Text('Hapus filter'),
                      ),
                    )
                  : EmptyView(
                      icon: Icons.spa_outlined,
                      message: 'Belum ada tanaman. Tambahkan tanaman pertamamu dan mulai catat pertumbuhannya.',
                      action: FilledButton.icon(
                        onPressed: () => context.push(AppRoutes.myPlantsAdd),
                        icon: const Icon(Icons.add),
                        label: const Text('Tambah tanaman'),
                      ),
                    ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              sliver: SliverList.separated(
                itemCount: plants.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final plant = plants[index];
                  return Dismissible(
                    key: ValueKey('plant-${plant.id}'),
                    direction: provider.isSelecting
                        ? DismissDirection.none
                        : DismissDirection.endToStart,
                    // The provider removes the card itself (optimistically) and
                    // may put it back, so the Dismissible never stays "dismissed".
                    confirmDismiss: (_) async {
                      if (await _confirmDelete(plant)) _delete(provider, plant);
                      return false;
                    },
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 24),
                      decoration: BoxDecoration(
                        color: AppColors.danger,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.delete_outline,
                        color: Colors.white,
                      ),
                    ),
                    child: PlantCard(
                      plant: plant,
                      selecting: provider.isSelecting,
                      selected: provider.selected.contains(plant.id),
                      onTap: provider.isSelecting
                          ? () => provider.toggleSelected(plant.id)
                          : () =>
                                context.push(AppRoutes.myPlantDetail(plant.id)),
                      onLongPress: () => provider.toggleSelected(plant.id),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );
  return result ?? false;
}

class _StatsRow extends StatelessWidget {
  final PlantStats stats;

  const _StatsRow({required this.stats});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StatTile(label: 'Total', value: stats.total, icon: Icons.spa_outlined),
        const SizedBox(width: 8),
        _StatTile(label: 'Aktif', value: stats.active, icon: Icons.trending_up),
        const SizedBox(width: 8),
        _StatTile(
          label: 'Selesai',
          value: stats.finished,
          icon: Icons.flag_outlined,
        ),
        const SizedBox(width: 8),
        _StatTile(
          label: 'Perlu dicek',
          value: stats.needsAttention,
          icon: Icons.warning_amber_rounded,
          highlight: stats.needsAttention > 0,
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;
  final bool highlight;

  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final color = highlight ? AppColors.warn : AppColors.primary;
    return Expanded(
      child: Semantics(
        label: '$label: $value',
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            color: highlight
                ? AppColors.sun.withValues(alpha: 0.2)
                : AppColors.surface,
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(height: 2),
              Text(
                '$value',
                style: textTheme.titleLarge?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  final PlantQuery query;
  final ValueChanged<PlantQuery> onChanged;

  const _FilterBar({required this.query, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (status, label) in const [
            (PlantStatusFilter.all, 'Semua'),
            (PlantStatusFilter.active, 'Aktif'),
            (PlantStatusFilter.finished, 'Selesai'),
          ])
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(
                label: Text(label),
                selected: query.status == status,
                onSelected: (_) => onChanged(query.copyWith(status: status)),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: FilterChip(
              avatar: const Icon(Icons.warning_amber_rounded, size: 16),
              label: const Text('Perlu dicek'),
              selected: query.health == HealthFilter.attention,
              onSelected: (on) => onChanged(
                query.copyWith(
                  health: on ? HealthFilter.attention : HealthFilter.all,
                ),
              ),
            ),
          ),
          // Index -1 means "all stages" (a null value would count as cancelling the menu).
          PopupMenuButton<int>(
            tooltip: 'Filter tahap',
            initialValue: query.stage?.index ?? -1,
            onSelected: (i) => onChanged(
              i < 0
                  ? query.copyWith(clearStage: true)
                  : query.copyWith(stage: GrowthStage.values[i]),
            ),
            itemBuilder: (context) => [
              const PopupMenuItem(value: -1, child: Text('Semua tahap')),
              for (final stage in GrowthStage.values)
                PopupMenuItem(value: stage.index, child: Text(stage.label)),
            ],
            child: Chip(
              avatar: const Icon(Icons.timeline, size: 16),
              label: Text(query.stage?.label ?? 'Tahap'),
              backgroundColor: query.stage == null
                  ? null
                  : AppColors.moss.withValues(alpha: 0.25),
            ),
          ),
          const SizedBox(width: 6),
          PopupMenuButton<PlantSort>(
            tooltip: 'Urutkan',
            initialValue: query.sort,
            onSelected: (sort) => onChanged(query.copyWith(sort: sort)),
            itemBuilder: (context) => [
              for (final sort in PlantSort.values)
                PopupMenuItem(value: sort, child: Text(sort.label)),
            ],
            child: Chip(
              avatar: const Icon(Icons.sort, size: 16),
              label: Text(query.sort.label),
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectionBar extends StatelessWidget {
  final int count;
  final int total;
  final VoidCallback onSelectAll;
  final VoidCallback onCancel;
  final VoidCallback onDelete;

  const _SelectionBar({
    required this.count,
    required this.total,
    required this.onSelectAll,
    required this.onCancel,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Batal pilih',
                color: AppColors.onPrimary,
                icon: const Icon(Icons.close),
                onPressed: onCancel,
              ),
              Expanded(
                child: Text(
                  '$count dipilih',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: AppColors.onPrimary),
                ),
              ),
              if (count < total)
                TextButton(
                  onPressed: onSelectAll,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.onPrimary,
                  ),
                  child: const Text('Pilih semua'),
                ),
              IconButton(
                tooltip: 'Hapus yang dipilih',
                color: AppColors.onPrimary,
                icon: const Icon(Icons.delete_outline),
                onPressed: onDelete,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
