import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/state_views.dart';
import '../../data/datasources/journal_remote_data_source.dart';
import '../../data/repositories/journal_repository_impl.dart';
import '../../domain/entities/journal_entry.dart';
import '../../domain/repositories/journal_repository.dart';
import '../providers/garden_journal_provider.dart';
import '../widgets/journal_entry_detail_sheet.dart';
import '../widgets/journal_style.dart';
import '../widgets/journal_timeline_card.dart';
import 'journal_entry_form_page.dart';
import 'journal_evaluation_page.dart';

/// Entry page of the Garden Journal module.
class GardenJournalPage extends StatelessWidget {
  final JournalRepository? repository;

  const GardenJournalPage({super.key, this.repository});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<GardenJournalProvider>(
      create: (context) {
        final repo =
            repository ??
            JournalRepositoryImpl(
              JournalRemoteDataSource(context.read<ApiClient>()),
            );
        return GardenJournalProvider(repo)..loadInitial();
      },
      child: const _GardenJournalView(),
    );
  }
}

class _GardenJournalView extends StatefulWidget {
  const _GardenJournalView();

  @override
  State<_GardenJournalView> createState() => _GardenJournalViewState();
}

class _GardenJournalViewState extends State<_GardenJournalView> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Map<DateTime, List<JournalEntry>> _groupEntriesByDate(
    List<JournalEntry> entries,
  ) {
    final groups = <DateTime, List<JournalEntry>>{};

    for (final entry in entries) {
      final date = DateTime(
        entry.entryDate.year,
        entry.entryDate.month,
        entry.entryDate.day,
      );

      groups.putIfAbsent(date, () => <JournalEntry>[]).add(entry);
    }

    return groups;
  }

  Widget _eventChip({
    required String label,
    required bool selected,
    required VoidCallback onSelected,
  }) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => onSelected(),
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.surface,
      side: BorderSide(
        color: selected ? AppColors.primary : AppColors.lineStrong,
      ),
      labelStyle: TextStyle(
        color: selected ? AppColors.onPrimary : AppColors.ink,
        fontWeight: FontWeight.w600,
      ),
      shape: const StadiumBorder(),
    );
  }

  String _dateGroupLabel(DateTime date) {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    final target = DateTime(date.year, date.month, date.day);
    final weekday = weekdays[target.weekday - 1];
    final formatted = '$weekday, ${JournalDateFormatter.shortDate(target)}';

    if (target == today) return 'Today · $formatted';
    if (target == yesterday) return 'Yesterday · $formatted';

    return formatted;
  }

  Future<void> _openForm({JournalEntry? existing}) async {
    final provider = context.read<GardenJournalProvider>();
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            JournalEntryFormPage(provider: provider, existingEntry: existing),
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existing == null
                ? 'Journal entry successfully created.'
                : 'Journal entry successfully updated.',
          ),
        ),
      );
    }
  }

  void _openEvaluations() {
    final provider = context.read<GardenJournalProvider>();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => JournalEvaluationPage(provider: provider),
      ),
    );
  }

  void _openDetail(JournalEntry entry) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (_) => JournalEntryDetailSheet(
        entry: entry,
        onEdit: () => _openForm(existing: entry),
        onDelete: () => _confirmDelete(entry),
      ),
    );
  }

  Future<void> _confirmDelete(JournalEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Journal Entry'),
        content: Text(
          'Are you sure you want to delete "${entry.title}" for ${entry.plantName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await context.read<GardenJournalProvider>().deleteEntry(entry.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Journal entry successfully deleted.')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _refreshTimeline() async {
    final provider = context.read<GardenJournalProvider>();

    await provider.refresh();

    if (!mounted) return;

    final error = provider.errorMessage;

    if (error == null || provider.entries.isEmpty) return;

    final messenger = ScaffoldMessenger.of(context);

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error)));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GardenJournalProvider>();

    if (provider.isLoading) {
      return const LoadingView(message: 'Memuat catatan Garden Journal...');
    }

    if (provider.errorMessage != null && provider.entries.isEmpty) {
      return ErrorView(
        message: provider.errorMessage!,
        onRetry: provider.loadInitial,
      );
    }

    final filtered = provider.filteredEntries;
    final groupedEntries = _groupEntriesByDate(filtered);

    final now = DateTime.now();

    final currentMonthCount = provider.entries.where((entry) {
      return entry.entryDate.year == now.year &&
          entry.entryDate.month == now.month;
    }).length;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        icon: const Icon(Icons.add),
        label: const Text('New entry'),
      ),
      body: RefreshIndicator(
        onRefresh: _refreshTimeline,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),

          children: [
            // Month header.
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        JournalDateFormatter.monthYear(now).toUpperCase(),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.muted,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$currentMonthCount entries',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              color: AppColors.ink,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _openEvaluations,
                  icon: const Icon(Icons.trending_up, size: 17),
                  label: const Text('Evaluations'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: const Size(0, 40),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Search.
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search plant or note',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: provider.searchQuery.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _searchController.clear();
                          provider.setSearchQuery('');
                        },
                      )
                    : null,
              ),
              onChanged: provider.setSearchQuery,
            ),
            const SizedBox(height: 12),

            // Event category filters.
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _eventChip(
                    label: 'All',
                    selected: provider.selectedType == null,
                    onSelected: () => provider.setTypeFilter(null),
                  ),
                  const SizedBox(width: 7),
                  for (final type in JournalEntryType.values) ...[
                    _eventChip(
                      label: type.label,
                      selected: provider.selectedType == type,
                      onSelected: () => provider.setTypeFilter(type),
                    ),
                    const SizedBox(width: 7),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Plant, period, and sorting filters.
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  if (provider.plantOptions.isNotEmpty) ...[
                    _FilterDropdownChip<String>(
                      label: provider.selectedPlantName.isEmpty
                          ? 'All plants'
                          : provider.selectedPlantName,
                      active: provider.selectedPlantName.isNotEmpty,
                      items: [
                        const PopupMenuItem<String>(
                          value: '',
                          child: Text('All plants'),
                        ),
                        for (final plant in provider.plantOptions)
                          PopupMenuItem<String>(
                            value: plant,
                            child: Text(plant),
                          ),
                      ],
                      onSelected: provider.setPlantFilter,
                    ),
                    const SizedBox(width: 7),
                  ],
                  _FilterDropdownChip<JournalPeriodFilter>(
                    label: provider.selectedPeriod.label,
                    active: provider.selectedPeriod != JournalPeriodFilter.all,
                    items: [
                      for (final period in JournalPeriodFilter.values)
                        PopupMenuItem<JournalPeriodFilter>(
                          value: period,
                          child: Text(period.label),
                        ),
                    ],
                    onSelected: provider.setPeriodFilter,
                  ),
                  const SizedBox(width: 7),
                  ActionChip(
                    avatar: Icon(
                      provider.newestFirst
                          ? Icons.arrow_downward
                          : Icons.arrow_upward,
                      size: 16,
                    ),
                    label: Text(provider.newestFirst ? 'Newest' : 'Oldest'),
                    onPressed: () =>
                        provider.setSortNewestFirst(!provider.newestFirst),
                  ),
                  if (provider.hasActiveFilters) ...[
                    const SizedBox(width: 5),
                    TextButton(
                      onPressed: () {
                        _searchController.clear();
                        provider.clearFilters();
                      },
                      child: const Text('Clear'),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Timeline heading.
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Journal timeline',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${filtered.length} shown',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.muted),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Empty states.
            if (provider.entries.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: EmptyView(
                  icon: Icons.menu_book_outlined,
                  message: 'Your garden story starts here.\nRecord a new leaf, flower, harvest, or challenge.',
                  action: FilledButton.icon(
                    onPressed: () => _openForm(),
                    icon: const Icon(Icons.add),
                    label: const Text('Create your first entry'),
                  ),
                ),
              )
            else if (filtered.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: EmptyView(
                  icon: Icons.search_off_outlined,
                  message: 'No matching entries. Try another search term or clear your filters.',
                  action: OutlinedButton(
                    onPressed: () {
                      _searchController.clear();
                      provider.clearFilters();
                    },
                    child: const Text('Clear filters'),
                  ),
                ),
              )
            else
              for (final group in groupedEntries.entries) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 10),
                  child: Text(
                    _dateGroupLabel(group.key),
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.muted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                for (var i = 0; i < group.value.length; i++)
                  JournalTimelineCard(
                    entry: group.value[i],
                    isFirst: i == 0,
                    isLast: i == group.value.length - 1,
                    isBusy: provider.isBusy(group.value[i].id),
                    onTap: () => _openDetail(group.value[i]),
                    onEdit: () => _openForm(existing: group.value[i]),
                    onDelete: () => _confirmDelete(group.value[i]),
                  ),
              ],
          ],
        ),
      ),
    );
  }
}

class _FilterDropdownChip<T> extends StatelessWidget {
  final String label;
  final bool active;
  final List<PopupMenuEntry<T>> items;
  final ValueChanged<T> onSelected;

  const _FilterDropdownChip({
    required this.label,
    required this.active,
    required this.items,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<T>(
      onSelected: onSelected,
      itemBuilder: (_) => items,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFE5EFE3) : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? AppColors.primary : AppColors.lineStrong,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: active ? AppColors.primary : AppColors.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.keyboard_arrow_down,
              size: 18,
              color: active ? AppColors.primary : AppColors.muted,
            ),
          ],
        ),
      ),
    );
  }
}
