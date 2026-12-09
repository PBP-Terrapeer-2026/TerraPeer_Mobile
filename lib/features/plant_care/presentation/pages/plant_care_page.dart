import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/state_views.dart';
import '../../data/datasources/care_task_remote_data_source.dart';
import '../../data/repositories/care_task_repository_impl.dart';
import '../../domain/entities/care_task.dart';
import '../../domain/repositories/care_task_repository.dart';
import '../providers/plant_care_provider.dart';
import '../widgets/care_filter_controls.dart';
import '../widgets/care_formatters.dart';
import '../widgets/care_task_card.dart';
import '../widgets/care_task_detail_sheet.dart';
import '../widgets/care_weather_card.dart';
import '../widgets/care_week_calendar.dart';
import 'care_task_form_page.dart';

/// Halaman utama modul Plant Care yang tampil di dalam [AppShell] bersama milik tim.
/// Mendukung `initialPlantId` dan `openNewTask` untuk integrasi langsung dari My Plants / Home.
class PlantCarePage extends StatelessWidget {
  final CareTaskRepository? repository;
  final int? initialPlantId;
  final bool openNewTask;

  const PlantCarePage({
    super.key,
    this.repository,
    this.initialPlantId,
    this.openNewTask = false,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<PlantCareProvider>(
      create: (ctx) => PlantCareProvider(
        repository ??
            CareTaskRepositoryImpl(
              CareTaskRemoteDataSource(ctx.read<ApiClient>()),
            ),
        initialPlantId: initialPlantId,
      )..loadAll(),
      child: _PlantCareView(openNewTask: openNewTask),
    );
  }
}

class _PlantCareView extends StatefulWidget {
  final bool openNewTask;

  const _PlantCareView({this.openNewTask = false});

  @override
  State<_PlantCareView> createState() => _PlantCareViewState();
}

class _PlantCareViewState extends State<_PlantCareView> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  bool _showFilters = false;
  int _weekOffset = 0;
  bool _didAutoOpenNewTask = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _showMessage(String message, {SnackBarAction? action}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), action: action));
  }

  Future<void> _openCreateForm(PlantCareProvider provider) async {
    if (provider.activePlants.isEmpty) {
      _showMessage(
        'Tambahkan tanaman aktif di My Plants terlebih dahulu untuk membuat tugas.',
      );
      return;
    }
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => CareTaskFormPage(
          plants: provider.plants,
          initialPlantId: provider.selectedPlantId,
          onSubmit: provider.createTask,
        ),
      ),
    );
    if (saved == true && mounted) {
      _showMessage('Tugas perawatan berhasil ditambahkan.');
    }
  }

  Future<void> _openEditForm(PlantCareProvider provider, CareTask task) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => CareTaskFormPage(
          plants: provider.plants,
          existingTask: task,
          onSubmit: (draft) => provider.updateTask(task.id, draft),
        ),
      ),
    );
    if (saved == true && mounted) {
      _showMessage('Perubahan tugas perawatan disimpan.');
    }
  }

  // Menyelesaikan tugas via API lalu menampilkan SnackBar dengan tombol 1-ketuk `Urungkan`.
  Future<void> _handleComplete(
    PlantCareProvider provider,
    CareTask task,
  ) async {
    try {
      final result = await provider.completeTask(task.id);
      if (!mounted) return;
      final note = result.nextId != null
          ? 'Tugas selesai. Jadwal berikutnya sudah dibuat.'
          : 'Tugas ditandai selesai.';
      _showMessage(
        note,
        action: SnackBarAction(
          label: 'Urungkan',
          onPressed: () => _handleUndo(provider, task),
        ),
      );
    } on ApiException catch (e) {
      _showMessage(e.message);
    } catch (_) {
      _showMessage('Gagal menyelesaikan tugas.');
    }
  }

  Future<void> _handleUndo(PlantCareProvider provider, CareTask task) async {
    try {
      await provider.undoTask(task.id);
      _showMessage('Tugas dikembalikan ke daftar menunggu.');
    } on ApiException catch (e) {
      _showMessage(e.message);
    } catch (_) {
      _showMessage('Gagal membatalkan penyelesaian tugas.');
    }
  }

  // Menyimpan tanggal lama sebelum ditunda ke besok agar `Urungkan` bisa mengembalikannya tepat seperti semula.
  Future<void> _handleSnooze(PlantCareProvider provider, CareTask task) async {
    final previousDate = task.dueDate;
    try {
      final updated = await provider.snoozeTaskToTomorrow(task);
      _showMessage(
        'Tugas "${updated.title}" ditunda ke ${formatCareDate(updated.dueDate)}.',
        action: SnackBarAction(
          label: 'Urungkan',
          onPressed: () =>
              _handleRestoreDueDate(provider, updated, previousDate),
        ),
      );
    } on ApiException catch (e) {
      _showMessage(e.message);
    } catch (_) {
      _showMessage('Gagal menunda jadwal tugas.');
    }
  }

  Future<void> _handleRestoreDueDate(
    PlantCareProvider provider,
    CareTask task,
    DateTime originalDate,
  ) async {
    try {
      await provider.restoreTaskDueDate(task, originalDate);
      _showMessage(
        'Jadwal "${task.title}" dikembalikan ke ${formatCareDate(originalDate)}.',
      );
    } on ApiException catch (e) {
      _showMessage(e.message);
    } catch (_) {
      _showMessage('Gagal mengembalikan tanggal jadwal.');
    }
  }

  Future<void> _handleDelete(PlantCareProvider provider, CareTask task) async {
    try {
      await provider.deleteTask(task.id);
      _showMessage('Tugas perawatan dihapus.');
    } on ApiException catch (e) {
      _showMessage(e.message);
    } catch (_) {
      _showMessage('Gagal menghapus tugas.');
    }
  }

  void _openDetail(PlantCareProvider provider, CareTask task) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => CareTaskDetailSheet(
        task: task,
        plantName: provider.plantNameFor(task),
        plantSpecies: provider.plantSpeciesFor(task),
        weatherAdvice: provider.weatherAdviceForTask(task),
        onComplete: () => _handleComplete(provider, task),
        onUndo: () => _handleUndo(provider, task),
        onEdit: () => _openEditForm(provider, task),
        onSnooze: task.isPending ? () => _handleSnooze(provider, task) : null,
        onDelete: () => _handleDelete(provider, task),
      ),
    );
  }

  Future<void> _resetFilters(PlantCareProvider provider) async {
    _debounce?.cancel();
    _searchController.clear();
    await provider.resetFilters();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PlantCareProvider>();

    if (widget.openNewTask &&
        !_didAutoOpenNewTask &&
        !provider.isLoading &&
        provider.errorMessage == null) {
      _didAutoOpenNewTask = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openCreateForm(provider);
      });
    }

    if (provider.isLoading && provider.tasks.isEmpty) {
      return const LoadingView(message: 'Memuat tugas perawatan...');
    }

    if (provider.errorMessage != null && provider.tasks.isEmpty) {
      return ErrorView(
        message: provider.errorMessage!,
        onRetry: provider.loadAll,
      );
    }

    final weatherPlant = provider.weatherTargetPlant;
    final inlineAlert = provider.errorMessage ?? provider.syncWarningMessage;
    final colors = Theme.of(context).colorScheme;
    final showFilterPanel =
        _showFilters ||
        provider.searchQuery.isNotEmpty ||
        provider.timeFilter != CareTimeFilter.all ||
        provider.selectedPlantId != null ||
        provider.actionFilter.isNotEmpty;

    // Menggunakan Stack agar FAB `+ Tambah tugas` melayang di kanan bawah tanpa membuat Scaffold kedua di dalam AppShell.
    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: provider.loadAll,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final horizontalPadding = constraints.maxWidth > 800
                  ? (constraints.maxWidth - 760) / 2
                  : 20.0;

              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  16,
                  horizontalPadding,
                  92,
                ),
                children: [
                  _HeroHeader(
                    provider: provider,
                    filtersOpen: showFilterPanel,
                    onToggleFilters: () =>
                        setState(() => _showFilters = !_showFilters),
                  ),
                  const SizedBox(height: 14),
                  // Tampilkan error pull-to-refresh atau sinkronisasi tanpa menghapus daftar tugas yang sudah dimuat.
                  if (inlineAlert != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: colors.error.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: colors.error.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            size: 18,
                            color: colors.error,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              inlineAlert,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: colors.error),
                            ),
                          ),
                          TextButton(
                            onPressed: provider.loadAll,
                            child: const Text('Muat ulang'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  CareWeekCalendarStrip(
                    weekOffset: _weekOffset,
                    selectedDate: provider.selectedDate,
                    pendingCountForDate: provider.pendingCountForDate,
                    onPreviousWeek: () => setState(() => _weekOffset--),
                    onNextWeek: () => setState(() => _weekOffset++),
                    onSelectDate: provider.toggleSelectedDate,
                  ),
                  const SizedBox(height: 14),
                  if (weatherPlant != null) ...[
                    CareWeatherCard(
                      plant: weatherPlant,
                      weather: provider.weather,
                      spaces: provider.spaces,
                      selectedDate: provider.selectedDate,
                      affectedTaskCount: provider.weatherAffectedTaskCount,
                      snoozeTaskCount: provider.weatherSnoozeTaskCount,
                      heatTaskCount: provider.weatherHeatTaskCount,
                      isLoading: provider.isLoadingWeather,
                      errorMessage: provider.weatherError,
                      unavailableOnServer: provider.weatherUnavailableOnServer,
                      onRetry: provider.loadWeather,
                      onSelectSpace: (spaceId) async {
                        try {
                          await provider.updateCareSpace(
                            weatherPlant.id,
                            spaceId,
                          );
                          _showMessage(
                            spaceId == null
                                ? 'Lokasi cuaca tanaman dikosongkan.'
                                : 'Lokasi cuaca tanaman diperbarui.',
                          );
                        } on ApiException catch (e) {
                          _showMessage(e.message);
                        } catch (_) {
                          _showMessage('Gagal menyimpan lokasi cuaca.');
                        }
                      },
                    ),
                    const SizedBox(height: 14),
                  ],
                  CareStatusSwitch(
                    statusFilter: provider.statusFilter,
                    todoCount: provider.visibleTodoCount,
                    doneCount: provider.visibleDoneCount,
                    allCount: provider.visibleAllCount,
                    onSelect: provider.setStatusFilter,
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      switchInCurve: Curves.easeOutCubic,
                      child: showFilterPanel
                          ? Padding(
                              key: const ValueKey('filter-panel-open'),
                              padding: const EdgeInsets.only(top: 12),
                              child: CareFilterPanel(
                                provider: provider,
                                searchController: _searchController,
                                onSearchChanged: (value) {
                                  _debounce?.cancel();
                                  if (value.trim().isEmpty) {
                                    provider.setSearchQuery('');
                                    return;
                                  }
                                  // Debounce 300ms supaya pencarian tidak memfilter ulang pada setiap ketikan.
                                  _debounce = Timer(
                                    const Duration(milliseconds: 300),
                                    () => provider.setSearchQuery(value),
                                  );
                                },
                                onReset: () => _resetFilters(provider),
                              ),
                            )
                          : (provider.selectedDate != null
                                ? Padding(
                                    key: const ValueKey('date-chip'),
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: ActionChip(
                                        avatar: const Icon(
                                          Icons.close,
                                          size: 16,
                                        ),
                                        label: Text(
                                          'Tanggal: ${formatCareDate(provider.selectedDate!)}',
                                        ),
                                        onPressed: provider.clearSelectedDate,
                                      ),
                                    ),
                                  )
                                : const SizedBox.shrink(
                                    key: ValueKey('filter-panel-closed'),
                                  )),
                    ),
                  ),
                  const SizedBox(height: 18),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    switchInCurve: Curves.easeOutCubic,
                    child: Column(
                      key: ValueKey<String>(
                        '${provider.statusFilter.name}-${provider.filteredTasks.isEmpty}',
                      ),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: _buildTaskSections(provider),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const CareTipCard(),
                ],
              );
            },
          ),
        ),
        Positioned(
          right: 20,
          bottom: 20,
          child: _AnimatedCareFab(onPressed: () => _openCreateForm(provider)),
        ),
      ],
    );
  }

  // Mengelompokkan tugas menjadi bagian TERLAMBAT, HARI INI, MENDATANG, dan SELESAI sesuai tab status aktif.
  List<Widget> _buildTaskSections(PlantCareProvider provider) {
    if (provider.filteredTasks.isEmpty) {
      return [_buildEmptyState(provider)];
    }

    if (provider.statusFilter == CareStatusFilter.completed) {
      return _buildSection(
        provider: provider,
        label: 'SELESAI',
        color: AppColors.primary,
        tasks: provider.completedTasks,
      );
    }

    final overdue = provider.overdueTasks;
    final today = provider.todayTasks;
    final upcoming = provider.upcomingTasks;
    final completed = provider.statusFilter == CareStatusFilter.all
        ? provider.completedTasks
        : const <CareTask>[];

    final sections = <Widget>[];
    void appendSection(String label, Color color, List<CareTask> items) {
      if (items.isEmpty) return;
      if (sections.isNotEmpty) sections.add(const SizedBox(height: 16));
      sections.addAll(
        _buildSection(
          provider: provider,
          label: label,
          color: color,
          tasks: items,
        ),
      );
    }

    appendSection('TERLAMBAT', AppColors.danger, overdue);
    appendSection('HARI INI', AppColors.primary, today);
    appendSection('MENDATANG', AppColors.primary, upcoming);
    appendSection('SELESAI', AppColors.muted, completed);
    return sections;
  }

  List<Widget> _buildSection({
    required PlantCareProvider provider,
    required String label,
    required Color color,
    required List<CareTask> tasks,
  }) {
    return [
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${tasks.length} tugas',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppColors.muted,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
      for (var i = 0; i < tasks.length; i++) ...[
        if (i > 0) const SizedBox(height: 10),
        CareTaskCard(
          task: tasks[i],
          plantName: provider.plantNameFor(tasks[i]),
          weatherAdvice: provider.weatherAdviceForTask(tasks[i]),
          isBusy: provider.isTaskBusy(tasks[i].id),
          onTap: () => _openDetail(provider, tasks[i]),
          onSnooze: tasks[i].isPending
              ? () => _handleSnooze(provider, tasks[i])
              : null,
          onLongPress: tasks[i].isPending
              ? () => _handleSnooze(provider, tasks[i])
              : null,
          onToggleCompletion: () => tasks[i].isCompleted
              ? _handleUndo(provider, tasks[i])
              : _handleComplete(provider, tasks[i]),
        ),
      ],
    ];
  }

  Widget _buildEmptyState(PlantCareProvider provider) {
    if (provider.plants.isEmpty) {
      return const EmptyView(
        icon: Icons.local_florist_outlined,
        message: 'Belum ada tanaman di akunmu. Tambahkan tanaman di My Plants untuk mulai membuat jadwal perawatan.',
      );
    }
    if (provider.tasks.isEmpty) {
      return EmptyView(
        icon: Icons.water_drop_outlined,
        message: 'Belum ada tugas perawatan.',
        action: provider.activePlants.isEmpty
            ? null
            : FilledButton.icon(
                onPressed: () => _openCreateForm(provider),
                icon: const Icon(Icons.add),
                label: const Text('Tambah tugas'),
              ),
      );
    }
    if (provider.hasActiveFilters) {
      return EmptyView(
        icon: Icons.filter_alt_off_outlined,
        message: 'Tidak ada tugas yang cocok dengan filter aktif.',
        action: OutlinedButton(
          onPressed: () => _resetFilters(provider),
          child: const Text('Reset filter'),
        ),
      );
    }
    return EmptyView(
      icon: provider.statusFilter == CareStatusFilter.completed
          ? Icons.check_circle_outline
          : Icons.task_alt,
      message: provider.statusFilter == CareStatusFilter.completed
          ? 'Belum ada tugas yang selesai.'
          : 'Semua tugas sudah selesai! Ketuk tombol Tambah tugas untuk membuat jadwal baru.',
    );
  }
}

class _HeroHeader extends StatelessWidget {
  final PlantCareProvider provider;
  final bool filtersOpen;
  final VoidCallback onToggleFilters;

  const _HeroHeader({
    required this.provider,
    required this.filtersOpen,
    required this.onToggleFilters,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selected = provider.selectedDate;
    final isToday = selected == null || isSameCareDay(selected, today);
    final anchor = selected ?? today;
    final count = switch (provider.statusFilter) {
      CareStatusFilter.completed => provider.visibleDoneCount,
      CareStatusFilter.all => provider.visibleAllCount,
      CareStatusFilter.pending => provider.visibleTodoCount,
    };

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                formatCareEyebrowDate(anchor),
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.muted,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.9,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                isToday ? 'Jadwal hari ini' : formatCareShortHeading(anchor),
                style: textTheme.headlineLarge?.copyWith(color: AppColors.ink),
              ),
              const SizedBox(height: 2),
              Text(
                '$count tugas',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.muted,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Cari & filter',
          onPressed: onToggleFilters,
          style: IconButton.styleFrom(
            backgroundColor: (filtersOpen || provider.hasActiveFilters)
                ? colors.primary.withValues(alpha: 0.12)
                : AppColors.surface,
            side: const BorderSide(color: AppColors.line),
          ),
          icon: Badge(
            isLabelVisible: provider.hasActiveFilters,
            backgroundColor: AppColors.clay,
            smallSize: 8,
            child: Icon(
              Icons.search,
              color: (filtersOpen || provider.hasActiveFilters)
                  ? colors.primary
                  : AppColors.ink,
            ),
          ),
        ),
      ],
    );
  }
}

class _AnimatedCareFab extends StatefulWidget {
  final VoidCallback onPressed;

  const _AnimatedCareFab({required this.onPressed});

  @override
  State<_AnimatedCareFab> createState() => _AnimatedCareFabState();
}

class _AnimatedCareFabState extends State<_AnimatedCareFab> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: _hovered ? 1.04 : 1.0,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        child: FloatingActionButton.extended(
          onPressed: widget.onPressed,
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          shape: const StadiumBorder(),
          icon: const Icon(Icons.add),
          label: const Text('Tambah tugas'),
        ),
      ),
    );
  }
}
