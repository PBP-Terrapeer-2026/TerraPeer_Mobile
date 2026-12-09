import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/state_views.dart';
import '../providers/garden_setup_provider.dart';
import '../widgets/garden_setup_scope.dart';
import '../widgets/growing_space_card.dart';
import '../widgets/garden_setup_styles.dart';

class GardenSetupPage extends StatelessWidget {
  const GardenSetupPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const GardenSetupScope(child: _GardenSetupBody());
  }
}

class _GardenSetupBody extends StatefulWidget {
  const _GardenSetupBody();

  @override
  State<_GardenSetupBody> createState() => _GardenSetupBodyState();
}

class _GardenSetupBodyState extends State<_GardenSetupBody> {
  String _filter = 'all';

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      context.read<GardenSetupProvider>().fetchSpaces();
    });
  }

  Future<void> _openPage(String path) async {
    await context.push<void>(path);

    if (!mounted) return;

    await context.read<GardenSetupProvider>().fetchSpaces();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GardenSetupProvider>();
    final theme = Theme.of(context);

    final spaces = provider.spaces;

    final filteredSpaces = spaces.where((space) {
      return _filter == 'all' || space.environment == _filter;
    }).toList();

    final totalPots = spaces.fold<int>(
      0,
      (total, space) => total + space.potCapacity,
    );

    final outdoorCount = spaces
        .where((space) => space.environment == 'outdoor')
        .length;

    return Scaffold(
      backgroundColor: AppColors.paper,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        onPressed: () {
          _openPage('${AppRoutes.gardenSetup}/new');
        },
        shape: const StadiumBorder(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah ruang'),
      ),
      body: RefreshIndicator(
        onRefresh: provider.fetchSpaces,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 96),
              children: [
                Text(
                  'RUANG TANAMMU',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.muted,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Atur tempat kamu menanam',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: _SummaryCard(
                        icon: Icons.yard_outlined,
                        value: spaces.length,
                        label: 'Ruang',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _SummaryCard(
                        icon: Icons.inventory_2_outlined,
                        value: totalPots,
                        label: 'Pot',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _SummaryCard(
                        icon: Icons.wb_sunny_outlined,
                        value: outdoorCount,
                        label: 'Outdoor',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                Wrap(
                  spacing: 8,
                  children: [
                    _filterChip('all', 'Semua'),
                    _filterChip('outdoor', 'Outdoor'),
                    _filterChip('indoor', 'Indoor'),
                  ],
                ),
                const SizedBox(height: 16),

                if (provider.isLoading)
                  const SizedBox(
                    height: 220,
                    child: LoadingView(message: 'Memuat ruang tanam...'),
                  )
                else if (provider.hasError)
                  SizedBox(
                    height: 280,
                    child: ErrorView(
                      message: provider.errorMessage!,
                      onRetry: provider.fetchSpaces,
                    ),
                  )
                else if (filteredSpaces.isEmpty)
                  SizedBox(
                    height: 260,
                    child: EmptyView(
                      icon: Icons.yard_outlined,
                      message: spaces.isEmpty
                          ? 'Belum ada ruang tanam.'
                          : 'Tidak ada ruang pada kategori ini.',
                      action: spaces.isEmpty
                          ? FilledButton.icon(
                              onPressed: () {
                                _openPage('${AppRoutes.gardenSetup}/new');
                              },
                              icon: const Icon(Icons.add),
                              label: const Text('Buat ruang pertama'),
                            )
                          : null,
                    ),
                  )
                else
                  for (final space in filteredSpaces)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: GrowingSpaceCard(
                        space: space,
                        onTap: () {
                          _openPage('${AppRoutes.gardenSetup}/${space.id}');
                        },
                      ),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _filterChip(String value, String label) {
    final selected = _filter == value;

    return ChoiceChip(
      label: Text(label),
      selected: selected,
      shape: GardenSetupStyles.pillShape,
      showCheckmark: false,
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.surface,
      checkmarkColor: AppColors.onPrimary,
      labelStyle: TextStyle(
        color: selected ? AppColors.onPrimary : AppColors.ink,
      ),
      onSelected: (_) {
        setState(() {
          _filter = value;
        });
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final IconData icon;
  final int value;
  final String label;

  const _SummaryCard({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircleAvatar(
                  radius: 12,
                  backgroundColor: GardenSetupStyles.greenTint,
                  child: Icon(icon, size: 14, color: AppColors.primary),
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('$value', style: theme.textTheme.headlineSmall),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              label,
              maxLines: 1,
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
