import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/state_views.dart';
import '../providers/garden_setup_provider.dart';
import '../widgets/garden_setup_scope.dart';
import '../widgets/growing_space_labels.dart';

class GrowingSpaceDetailPage extends StatelessWidget {
  final int spaceId;

  const GrowingSpaceDetailPage({super.key, required this.spaceId});

  @override
  Widget build(BuildContext context) {
    return GardenSetupScope(child: _GrowingSpaceDetailBody(spaceId: spaceId));
  }
}

class _GrowingSpaceDetailBody extends StatefulWidget {
  final int spaceId;

  const _GrowingSpaceDetailBody({required this.spaceId});

  @override
  State<_GrowingSpaceDetailBody> createState() =>
      _GrowingSpaceDetailBodyState();
}

class _GrowingSpaceDetailBodyState extends State<_GrowingSpaceDetailBody> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load() async {
    await context.read<GardenSetupProvider>().fetchSpaceDetail(widget.spaceId);
  }

  Future<void> _edit() async {
    await context.push<void>('${AppRoutes.gardenSetup}/${widget.spaceId}/edit');

    if (mounted) await _load();
  }

  Future<void> _delete() async {
    final provider = context.read<GardenSetupProvider>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus ruang?'),
        content: const Text(
          'Ruang tanam ini akan dihapus. '
          'Pastikan tidak ada data terkait yang masih dibutuhkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    final deleted = await provider.deleteSpace(widget.spaceId);

    if (!mounted) return;

    if (deleted) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.gardenSetup);
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Ruang gagal dihapus.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GardenSetupProvider>();
    final space = provider.selectedSpace;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(
        title: const Text('Detail ruang'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.gardenSetup);
            }
          },
        ),
        actions: [
          IconButton(
            tooltip: 'Edit ruang',
            onPressed:
                space == null || provider.isDeleting || provider.isLoadingDetail
                ? null
                : _edit,
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Hapus ruang',
            onPressed:
                space == null || provider.isDeleting || provider.isLoadingDetail
                ? null
                : _delete,
            icon: const Icon(Icons.delete_outline, color: AppColors.danger),
          ),
        ],
      ),
      body: provider.isLoadingDetail
          ? const LoadingView()
          : space == null
          ? provider.hasError
                ? ErrorView(message: provider.errorMessage!, onRetry: _load)
                : const LoadingView()
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (provider.isDeleting) const LinearProgressIndicator(),

                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        gradient: const LinearGradient(
                          colors: [Color(0xFFF3E8C7), Color(0xFFDDE8D3)],
                        ),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: AppColors.surface,
                            child: Icon(
                              space.environment == 'indoor'
                                  ? Icons.home_outlined
                                  : Icons.wb_sunny_outlined,
                              color: AppColors.primary,
                              size: 30,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${space.spaceType} · ${space.environment}'
                                      .toUpperCase(),
                                  style: theme.textTheme.labelSmall,
                                ),
                                Text(
                                  space.name,
                                  style: theme.textTheme.headlineSmall,
                                ),
                                Text(
                                  [
                                    space.city,
                                    space.region,
                                    space.country,
                                  ].where((v) => v.isNotEmpty).join(', '),
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    _section(
                      context,
                      'Profil ruang',
                      Column(
                        children: [
                          _info(
                            Icons.wb_sunny_outlined,
                            'Sinar matahari',
                            '${space.sunlightRange} jam/hari',
                          ),
                          _info(
                            Icons.light_mode_outlined,
                            'Paparan',
                            GrowingSpaceLabels.lightExposures[space
                                    .lightExposure] ??
                                space.lightExposure,
                          ),
                          _info(
                            Icons.water_drop_outlined,
                            'Akses hujan',
                            GrowingSpaceLabels.rainAccesses[space.rainAccess] ??
                                space.rainAccess,
                          ),
                          _info(
                            Icons.grass,
                            'Media tanam',
                            GrowingSpaceLabels.growingMedia[space
                                    .growingMedium] ??
                                space.growingMedium,
                          ),
                          _info(
                            Icons.inventory_2_outlined,
                            'Kapasitas',
                            '${space.potCapacity} pot',
                          ),
                          _info(
                            Icons.schedule,
                            'Perawatan',
                            GrowingSpaceLabels.careOptions[space
                                    .careAvailability] ??
                                space.careAvailability,
                          ),
                          _info(
                            Icons.check_circle_outline,
                            'Penyangga',
                            GrowingSpaceLabels.supportOptions[space
                                    .supportAvailable] ??
                                space.supportAvailable,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    _section(
                      context,
                      'Lokasi',
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _info(
                            Icons.location_on_outlined,
                            'Koordinat',
                            '${space.latitude.toStringAsFixed(4)}, '
                                '${space.longitude.toStringAsFixed(4)}',
                          ),
                          _info(Icons.schedule, 'Zona waktu', space.timezone),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    _section(
                      context,
                      'Catatan',
                      Text(
                        space.notes.isEmpty
                            ? 'Belum ada catatan.'
                            : space.notes,
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _section(BuildContext context, String title, Widget content) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            content,
          ],
        ),
      ),
    );
  }

  Widget _info(IconData icon, String label, String value) {
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: AppColors.primary),
      title: Text(label),
      subtitle: Text(
        value,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
      ),
    );
  }
}
