import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/authenticated_image.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/check_in.dart';
import '../../domain/entities/plant.dart';
import '../../domain/entities/plant_photo.dart';
import '../formatting.dart';
import '../my_plants_routes.dart';
import '../providers/my_plants_provider.dart';
import '../providers/plant_detail_provider.dart';
import '../widgets/photo_source_sheet.dart';
import '../widgets/plant_thumbnail.dart';
import '../widgets/stage_badge.dart';
import '../widgets/stage_progress.dart';
import '../my_plants_icons.dart';

/// One plant: growth stage, daily check-in, and photo diary.
class PlantDetailPage extends StatelessWidget {
  const PlantDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PlantDetailProvider>();
    final plant = provider.plant;

    return Scaffold(
      appBar: AppBar(
        leading: const MyPlantsBackButton(),
        title: Text(plant?.name ?? 'Detail tanaman'),
        actions: plant == null
            ? null
            : [
                IconButton(
                  tooltip: 'Rekap pertumbuhan',
                  icon: const Icon(Icons.auto_stories_outlined),
                  onPressed: () =>
                      context.push(AppRoutes.myPlantRecap(plant.id)),
                ),
                IconButton(
                  tooltip: 'Edit',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => _edit(context, provider, plant),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Lainnya',
                  onSelected: (_) => _delete(context, plant),
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'delete',
                      child: Text('Hapus tanaman'),
                    ),
                  ],
                ),
              ],
      ),
      body: switch (provider.state) {
        LoadState.idle || LoadState.loading => const LoadingView(),
        LoadState.error => ErrorView(
          message: provider.error!,
          onRetry: provider.load,
        ),
        LoadState.ready => RefreshIndicator(
          onRefresh: provider.load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              _Header(plant: plant!),
              const SizedBox(height: 16),
              _StageSection(plant: plant, busy: provider.busy),
              const SizedBox(height: 16),
              const _CheckInSection(),
              const SizedBox(height: 16),
              const _PhotoDiary(),
              if (plant.notes.isNotEmpty) ...[
                const SizedBox(height: 16),
                _Section(title: 'Catatan', child: Text(plant.notes)),
              ],
            ],
          ),
        ),
      },
    );
  }

  Future<void> _edit(
    BuildContext context,
    PlantDetailProvider provider,
    Plant plant,
  ) async {
    final updated = await context.push<Plant>(AppRoutes.myPlantEdit(plant.id));
    if (updated != null) provider.replacePlant(updated);
  }

  Future<void> _delete(BuildContext context, Plant plant) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Hapus ${plant.name}?'),
        content: const Text(
          'Foto dan check-in tanaman ini juga ikut terhapus. Tindakan ini tidak bisa dibatalkan.',
        ),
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
    if (ok != true || !context.mounted) return;
    final list = context.read<MyPlantsProvider>();
    final messenger = ScaffoldMessenger.of(context);
    // Leave first: the list already shows the plant gone (optimistic).
    context.canPop() ? context.pop() : context.go(AppRoutes.myPlants);
    try {
      await list.deletePlant(plant.id);
      messenger.showSnackBar(SnackBar(content: Text('${plant.name} dihapus.')));
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}

/// Shows the server's message; for uploads the `photo` field error is the useful one.
void _showError(BuildContext context, ApiException e) {
  final message = e.errorFor('photo') ?? e.message;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

class _Section extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? trailing;

  const _Section({required this.title, required this.child, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final Plant plant;

  const _Header({required this.plant});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Hero(
          tag: 'plant-${plant.id}',
          child: PlantThumbnail(plant: plant, size: 96, radius: 16),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(plant.name, style: textTheme.headlineSmall),
              Text(
                plant.speciesName,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.muted,
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  StageBadge(stage: plant.stage),
                  if (plant.latestCondition case final condition?
                      when condition.needsAttention)
                    AttentionBadge(condition: condition),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Ditanam ${formatDate(plant.plantedOn)} · ${dayLabel(plant.daysGrowing)}',
                style: textTheme.bodySmall?.copyWith(color: AppColors.muted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// --- stage ---------------------------------------------------------------------

class _StageSection extends StatelessWidget {
  final Plant plant;
  final bool busy;

  const _StageSection({required this.plant, required this.busy});

  @override
  Widget build(BuildContext context) {
    return _Section(
      title: 'Tahap pertumbuhan',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StageProgress(current: plant.stage),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: busy ? null : () => _openStageSheet(context, plant),
            icon: const Icon(Icons.swap_horiz),
            label: const Text('Ganti tahap'),
          ),
        ],
      ),
    );
  }

  Future<void> _openStageSheet(BuildContext context, Plant plant) async {
    final provider = context.read<PlantDetailProvider>();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      // The sheet is another route: hand it this page's provider.
      builder: (_) => ChangeNotifierProvider.value(
        value: provider,
        child: _StageChangeSheet(current: plant.stage),
      ),
    );
  }
}

class _StageChangeSheet extends StatefulWidget {
  final GrowthStage current;

  const _StageChangeSheet({required this.current});

  @override
  State<_StageChangeSheet> createState() => _StageChangeSheetState();
}

class _StageChangeSheetState extends State<_StageChangeSheet> {
  /// Suggest the next stage; a finished plant can only go back.
  late GrowthStage _stage = widget.current == GrowthStage.finished
      ? GrowthStage.harvesting
      : GrowthStage.values[widget.current.index + 1];
  final _caption = TextEditingController();
  PhotoUpload? _photo;
  String? _error;

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final photo = await pickPlantPhoto(context);
    if (photo != null && mounted) setState(() => _photo = photo);
  }

  Future<void> _save(PlantDetailProvider provider) async {
    final photo = _photo;
    if (photo == null) {
      setState(() => _error = 'Tambahkan foto tanaman di tahap barunya.');
      return;
    }
    setState(() => _error = null);
    try {
      await provider.changeStage(_stage, photo, caption: _caption.text);
      if (mounted) Navigator.pop(context);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.errorFor('photo') ?? e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PlantDetailProvider>();
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Ganti tahap', style: textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Sertakan foto tanaman sekarang supaya perjalanan tumbuhnya tercatat di rekap.',
              style: textTheme.bodySmall?.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final stage in GrowthStage.values)
                  if (stage != widget.current)
                    ChoiceChip(
                      avatar: Icon(stage.icon, size: 16),
                      label: Text(stage.label),
                      selected: _stage == stage,
                      onSelected: provider.busy
                          ? null
                          : (_) => setState(() => _stage = stage),
                    ),
              ],
            ),
            const SizedBox(height: 16),
            _PhotoField(photo: _photo, onPick: provider.busy ? null : _pick),
            const SizedBox(height: 12),
            TextField(
              controller: _caption,
              enabled: !provider.busy,
              maxLength: 200,
              decoration: const InputDecoration(
                labelText: 'Keterangan (opsional)',
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  _error!,
                  style: const TextStyle(color: AppColors.danger),
                ),
              ),
            FilledButton(
              onPressed: provider.busy ? null : () => _save(provider),
              child: provider.busy
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text('Pindah ke ${_stage.label}'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Preview of a picked photo with a button to pick (another) one.
class _PhotoField extends StatelessWidget {
  final PhotoUpload? photo;
  final VoidCallback? onPick;

  const _PhotoField({required this.photo, required this.onPick});

  @override
  Widget build(BuildContext context) {
    final picked = photo;
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox.square(
            dimension: 72,
            child: picked == null
                ? const ColoredBox(
                    color: AppColors.paper,
                    child: Icon(Icons.image_outlined, color: AppColors.muted),
                  )
                : Image.memory(
                    picked.bytes,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const ColoredBox(
                          color: AppColors.paper,
                          child: Icon(
                            Icons.broken_image_outlined,
                            color: AppColors.muted,
                          ),
                        ),
                  ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onPick,
            icon: const Icon(Icons.add_a_photo_outlined),
            label: Text(picked == null ? 'Tambah foto' : 'Ganti foto'),
          ),
        ),
      ],
    );
  }
}

// --- check-ins -------------------------------------------------------------------

class _CheckInSection extends StatefulWidget {
  const _CheckInSection();

  @override
  State<_CheckInSection> createState() => _CheckInSectionState();
}

class _CheckInSectionState extends State<_CheckInSection> {
  final _note = TextEditingController();
  bool _showAll = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _checkIn(
    PlantDetailProvider provider,
    PlantCondition condition,
  ) async {
    final note = _note.text;
    _note.clear();
    try {
      await provider.addCheckIn(condition, note: note);
    } on ApiException catch (e) {
      if (!mounted) return;
      _note.text = note;
      _showError(context, e);
    }
  }

  Future<void> _delete(PlantDetailProvider provider, CheckIn checkIn) async {
    try {
      await provider.deleteCheckIn(checkIn.id);
    } on ApiException catch (e) {
      if (mounted) _showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PlantDetailProvider>();
    final textTheme = Theme.of(context).textTheme;
    final today = provider.todaysCheckIn;
    final history = provider.checkIns;
    final shown = _showAll ? history : history.take(5).toList();

    return _Section(
      title: 'Check-in harian',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (today != null)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                today.condition.icon,
                color: today.condition.needsAttention
                    ? AppColors.warn
                    : AppColors.primary,
              ),
              title: Text('Hari ini: ${today.condition.label}'),
              subtitle: Text(
                today.isPending
                    ? 'Menyimpan...'
                    : 'Check-in berikutnya bisa besok.',
              ),
            )
          else ...[
            Text(
              'Bagaimana kondisi tanamanmu hari ini?',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final condition in PlantCondition.values)
                  ActionChip(
                    avatar: Icon(condition.icon, size: 16),
                    label: Text(condition.label),
                    onPressed: () => _checkIn(provider, condition),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _note,
              maxLength: 200,
              decoration: const InputDecoration(
                labelText: 'Catatan singkat (opsional)',
                isDense: true,
              ),
            ),
          ],
          if (history.isNotEmpty) ...[
            const Divider(),
            for (final checkIn in shown)
              ListTile(
                key: ValueKey('check-in-${checkIn.id}'),
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  checkIn.condition.icon,
                  size: 20,
                  color: checkIn.condition.needsAttention
                      ? AppColors.warn
                      : AppColors.primary,
                ),
                title: Text(checkIn.condition.label),
                subtitle: Text(
                  [
                    formatDate(checkIn.checkedOn),
                    if (checkIn.note.isNotEmpty) checkIn.note,
                  ].join(' · '),
                ),
                trailing: checkIn.isPending
                    ? const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : IconButton(
                        tooltip: 'Hapus check-in',
                        icon: const Icon(Icons.delete_outline, size: 20),
                        onPressed: () => _delete(provider, checkIn),
                      ),
              ),
            if (history.length > 5)
              TextButton(
                onPressed: () => setState(() => _showAll = !_showAll),
                child: Text(
                  _showAll
                      ? 'Tampilkan lebih sedikit'
                      : 'Lihat semua (${history.length})',
                ),
              ),
          ],
        ],
      ),
    );
  }
}

// --- photo diary -----------------------------------------------------------------

class _PhotoDiary extends StatelessWidget {
  const _PhotoDiary();

  Future<void> _add(BuildContext context, PlantDetailProvider provider) async {
    final photo = await pickPlantPhoto(context);
    if (photo == null || !context.mounted) return;
    try {
      await provider.addPhoto(photo);
    } on ApiException catch (e) {
      if (context.mounted) _showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PlantDetailProvider>();
    final photos = provider.photos;
    return _Section(
      title: 'Diari foto (${photos.length})',
      trailing: TextButton.icon(
        onPressed: provider.busy ? null : () => _add(context, provider),
        icon: const Icon(Icons.add_a_photo_outlined, size: 18),
        label: const Text('Tambah'),
      ),
      child: photos.isEmpty
          ? Text(
              'Belum ada foto. Foto rutin membantu melihat perkembangan tanaman.',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.muted),
            )
          : GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 140,
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
              ),
              itemCount: photos.length,
              itemBuilder: (context, index) {
                final photo = photos[index];
                return Semantics(
                  button: true,
                  label: 'Foto ${dayLabel(photo.day)}, ${photo.stage.label}',
                  child: InkWell(
                    onTap: () => _open(context, provider, photo),
                    borderRadius: BorderRadius.circular(10),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          AuthenticatedImage(url: photo.url),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: Container(
                              color: Colors.black45,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              child: Text(
                                dayLabel(photo.day),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _open(
    BuildContext context,
    PlantDetailProvider provider,
    PlantPhoto photo,
  ) async {
    final delete = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: AuthenticatedImage(url: photo.url, fit: BoxFit.contain),
            ),
            ListTile(
              title: Text('${dayLabel(photo.day)} · ${photo.stage.label}'),
              subtitle: Text(
                [
                  photo.kind.label,
                  formatDate(photo.createdAt),
                  if (photo.caption.isNotEmpty) photo.caption,
                ].join(' · '),
              ),
            ),
            OverflowBar(
              alignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.danger,
                  ),
                  child: const Text('Hapus foto'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Tutup'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (delete != true || !context.mounted) return;
    try {
      await provider.deletePhoto(photo.id);
    } on ApiException catch (e) {
      if (context.mounted) _showError(context, e);
    }
  }
}
