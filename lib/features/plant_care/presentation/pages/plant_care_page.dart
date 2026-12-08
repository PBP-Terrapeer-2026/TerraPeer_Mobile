import 'dart:async';

import 'package:flutter/material.dart';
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
import '../widgets/care_task_card.dart';
import '../widgets/care_task_detail_sheet.dart';
import '../widgets/care_weather_card.dart';
import '../widgets/care_week_calendar.dart';
import 'care_task_form_page.dart';

/// Entry page of the Plant Care module.
///
/// Uses the group's [AppShell] for navigation and AppBar; only renders
/// the Plant Care body content.
class PlantCarePage extends StatelessWidget {
  final CareTaskRepository? repository;

  const PlantCarePage({super.key, this.repository});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<PlantCareProvider>(
      create: (ctx) => PlantCareProvider(
        repository ??
            CareTaskRepositoryImpl(
              CareTaskRemoteDataSource(ctx.read<ApiClient>()),
            ),
      )..loadAll(),
      child: const _PlantCareView(),
    );
  }
}

class _PlantCareView extends StatefulWidget {
  const _PlantCareView();

  @override
  State<_PlantCareView> createState() => _PlantCareViewState();
}

class _PlantCareViewState extends State<_PlantCareView> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  bool _showFilters = false;
  int _weekOffset = 0;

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
      ..showSnackBar(
        SnackBar(content: Text(message), action: action),
      );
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

  Future<void> _handleComplete(PlantCareProvider provider, CareTask task) async {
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

  Future<void> _handleSnooze(PlantCareProvider provider, CareTask task) async {
    try {
      final updated = await provider.snoozeTaskToTomorrow(task);
      _showMessage(
        'Tugas "${updated.title}" ditunda ke ${formatCareDate(updated.dueDate)}.',
      );
    } on ApiException catch (e) {
      _showMessage(e.message);
    } catch (_) {
      _showMessage('Gagal menunda jadwal tugas.');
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
        onComplete: () => _handleComplete(provider, task),
        onUndo: () => _handleUndo(provider, task),
        onEdit: () => _openEditForm(provider, task),
        onSnooze: task.isPending ? () => _handleSnooze(provider, task) : null,
        onDelete: () => _handleDelete(provider, task),
      ),
    );
  }

  Future<void> _resetFilters(PlantCareProvider provider) async {
    _searchController.clear();
    await provider.resetFilters();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PlantCareProvider>();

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
    final showFilterPanel = _showFilters ||
        provider.searchQuery.isNotEmpty ||
        provider.selectedPlantId != null ||
        provider.actionFilter.isNotEmpty;

    return RefreshIndicator(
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
              28,
            ),
            children: [
              _HeroHeader(
                provider: provider,
                filtersOpen: showFilterPanel,
                onToggleFilters: () =>
                    setState(() => _showFilters = !_showFilters),
                onAddTask: () => _openCreateForm(provider),
              ),
              const SizedBox(height: 14),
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
                onSelect: provider.setStatusFilter,
              ),
              if (showFilterPanel) ...[
                const SizedBox(height: 12),
                CareFilterPanel(
                  provider: provider,
                  searchController: _searchController,
                  onSearchChanged: (value) {
                    _debounce?.cancel();
                    _debounce = Timer(
                      const Duration(milliseconds: 300),
                      () => provider.setSearchQuery(value),
                    );
                  },
                  onReset: () => _resetFilters(provider),
                ),
              ] else if (provider.selectedDate != null) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: ActionChip(
                    avatar: const Icon(Icons.close, size: 16),
                    label: Text(
                      'Tanggal: ${formatCareDate(provider.selectedDate!)}',
                    ),
                    onPressed: provider.clearSelectedDate,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              ..._buildTaskSections(provider),
              const SizedBox(height: 18),
              const CareTipCard(),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _buildTaskSections(PlantCareProvider provider) {
    if (provider.filteredTasks.isEmpty) {
      return [_buildEmptyState(provider)];
    }

    if (provider.statusFilter == CareStatusFilter.completed) {
      return _buildSection(
        provider: provider,
        label: 'COMPLETED',
        color: AppColors.primary,
        tasks: provider.completedTasks,
      );
    }

    final overdue = provider.overdueTasks;
    final today = provider.todayTasks;
    final upcoming = provider.upcomingTasks;

    return [
      if (overdue.isNotEmpty) ...[
        ..._buildSection(
          provider: provider,
          label: 'OVERDUE',
          color: AppColors.danger,
          tasks: overdue,
        ),
        const SizedBox(height: 16),
      ],
      if (today.isNotEmpty) ...[
        ..._buildSection(
          provider: provider,
          label: 'TODAY',
          color: AppColors.primary,
          tasks: today,
        ),
        const SizedBox(height: 16),
      ],
      if (upcoming.isNotEmpty)
        ..._buildSection(
          provider: provider,
          label: 'UPCOMING',
          color: AppColors.primary,
          tasks: upcoming,
        ),
    ];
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
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
        ),
      ),
      for (var i = 0; i < tasks.length; i++) ...[
        if (i > 0) const SizedBox(height: 10),
        CareTaskCard(
          task: tasks[i],
          plantName: provider.plantNameFor(tasks[i]),
          isBusy: provider.isTaskBusy(tasks[i].id),
          onTap: () => _openDetail(provider, tasks[i]),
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
        message:
            'Belum ada tanaman di akunmu. Tambahkan tanaman di My Plants untuk mulai membuat jadwal perawatan.',
      );
    }
    if (provider.tasks.isEmpty) {
      return EmptyView(
        icon: Icons.water_drop_outlined,
        message:
            'Belum ada tugas perawatan. Buat jadwal perawatan pertamamu sekarang.',
        action: provider.activePlants.isEmpty
            ? null
            : FilledButton.icon(
                onPressed: () => _openCreateForm(provider),
                icon: const Icon(Icons.add),
                label: const Text('Tambah Tugas'),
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
          : 'Semua tugas sudah selesai! Ketuk tombol + untuk menambah tugas baru.',
    );
  }
}

class _HeroHeader extends StatelessWidget {
  final PlantCareProvider provider;
  final bool filtersOpen;
  final VoidCallback onToggleFilters;
  final VoidCallback onAddTask;

  const _HeroHeader({
    required this.provider,
    required this.filtersOpen,
    required this.onToggleFilters,
    required this.onAddTask,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selected = provider.selectedDate;
    final isToday = selected == null ||
        (selected.year == today.year &&
            selected.month == today.month &&
            selected.day == today.day);
    final anchor = selected ?? today;
    final count = provider.statusFilter == CareStatusFilter.completed
        ? provider.visibleDoneCount
        : provider.visibleTodoCount;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isToday ? 'Today' : _shortHeading(anchor),
                style: textTheme.headlineLarge?.copyWith(color: AppColors.ink),
              ),
              const SizedBox(height: 2),
              Text(
                '${_fullDateLabel(anchor)} · $count tugas',
                style: textTheme.bodySmall?.copyWith(color: AppColors.muted),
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
          icon: Icon(
            Icons.tune,
            color: (filtersOpen || provider.hasActiveFilters)
                ? colors.primary
                : AppColors.ink,
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          tooltip: 'Tambah Tugas',
          onPressed: onAddTask,
          constraints: const BoxConstraints.tightFor(width: 44, height: 44),
          style: IconButton.styleFrom(
            backgroundColor: colors.primary,
            foregroundColor: colors.onPrimary,
          ),
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }

  static String _shortHeading(DateTime date) {
    const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${days[date.weekday - 1]}, ${date.day} ${months[date.month - 1]}';
  }

  static String _fullDateLabel(DateTime date) {
    const days = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${days[date.weekday - 1]}, ${date.day} ${months[date.month - 1]}';
  }
}
