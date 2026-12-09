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

  static const _chipOrder = [
    JournalEntryType.growth,
    JournalEntryType.harvest,
    JournalEntryType.issue,
    JournalEntryType.flowering,
    JournalEntryType.general,
  ];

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

  Future<void> _openFilterSheet(GardenJournalProvider provider) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final textTheme = Theme.of(context).textTheme;
            return SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Filter & sort',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleMedium?.copyWith(
                              color: AppColors.ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (provider.hasActiveFilters)
                          TextButton(
                            onPressed: () {
                              _searchController.clear();
                              provider.clearFilters();
                              setModalState(() {});
                            },
                            child: const Text('Reset all'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (provider.plantOptions.isNotEmpty) ...[
                      Text(
                        'Plant',
                        style: textTheme.titleSmall?.copyWith(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _FilterPill(
                            label: 'All plants',
                            selected: provider.selectedPlantName.isEmpty,
                            onTap: () {
                              provider.setPlantFilter('');
                              setModalState(() {});
                            },
                          ),
                          for (final plant in provider.plantOptions)
                            _FilterPill(
                              label: plant,
                              selected: provider.selectedPlantName == plant,
                              onTap: () {
                                provider.setPlantFilter(plant);
                                setModalState(() {});
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],
                    Text(
                      'Time period',
                      style: textTheme.titleSmall?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final period in JournalPeriodFilter.values)
                          _FilterPill(
                            label: period.label,
                            selected: provider.selectedPeriod == period,
                            onTap: () {
                              provider.setPeriodFilter(period);
                              setModalState(() {});
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Sort order',
                      style: textTheme.titleSmall?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _FilterPill(
                          label: 'Newest first',
                          selected: provider.newestFirst,
                          onTap: () {
                            provider.setSortNewestFirst(true);
                            setModalState(() {});
                          },
                        ),
                        _FilterPill(
                          label: 'Oldest first',
                          selected: !provider.newestFirst,
                          onTap: () {
                            provider.setSortNewestFirst(false);
                            setModalState(() {});
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => Navigator.pop(sheetContext),
                        style: FilledButton.styleFrom(
                          shape: const StadiumBorder(),
                        ),
                        child: const Text('Apply'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _refreshTimeline() async {
    final provider = context.read<GardenJournalProvider>();
    await provider.refresh();
    if (!mounted) return;

    final error = provider.errorMessage;
    if (error == null || provider.entries.isEmpty) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error)));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GardenJournalProvider>();
    final textTheme = Theme.of(context).textTheme;

    if (provider.isLoading) {
      return const LoadingView(message: 'Loading Garden Journal entries...');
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

    final secondaryFilterCount =
        (provider.selectedPlantName.isNotEmpty ? 1 : 0) +
        (provider.selectedPeriod != JournalPeriodFilter.all ? 1 : 0) +
        (!provider.newestFirst ? 1 : 0);

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: const Icon(Icons.add),
        label: const Text(
          'New entry',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _refreshTimeline,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
          children: [
            // Month header + Monthly evaluation pill button.
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        JournalDateFormatter.monthYear(now).toUpperCase(),
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.muted,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.9,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        currentMonthCount == 1
                            ? '1 entry'
                            : '$currentMonthCount entries',
                        style: textTheme.headlineSmall?.copyWith(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: const Color(0xFFF3EBD3),
                  shape: const StadiumBorder(
                    side: BorderSide(color: Color(0xFFE7DCB9)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: _openEvaluations,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.trending_up,
                            size: 17,
                            color: Color(0xFF6B5324),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Monthly evaluation',
                            style: textTheme.labelLarge?.copyWith(
                              color: const Color(0xFF4F3D1B),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Category filter pills (wrapped like Figma).
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _FilterPill(
                  label: 'All',
                  selected: provider.selectedType == null,
                  showCheckWhenSelected: true,
                  onTap: () => provider.setTypeFilter(null),
                ),
                for (final type in _chipOrder)
                  _FilterPill(
                    label: type.label,
                    selected: provider.selectedType == type,
                    showCheckWhenSelected: true,
                    onTap: () => provider.setTypeFilter(type),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Compact Search + Filter/Sort trigger row.
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: provider.setSearchQuery,
                    style: textTheme.bodyMedium?.copyWith(color: AppColors.ink),
                    decoration: InputDecoration(
                      hintText: 'Search plant or note',
                      hintStyle: textTheme.bodyMedium?.copyWith(
                        color: AppColors.muted,
                      ),
                      isDense: true,
                      filled: true,
                      fillColor: AppColors.surface,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      prefixIcon: const Icon(
                        Icons.search,
                        size: 19,
                        color: AppColors.muted,
                      ),
                      prefixIconConstraints: const BoxConstraints(
                        minWidth: 40,
                        minHeight: 36,
                      ),
                      suffixIcon: provider.searchQuery.isNotEmpty
                          ? IconButton(
                              tooltip: 'Clear search',
                              icon: const Icon(Icons.close, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                provider.setSearchQuery('');
                              },
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(color: AppColors.line),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(color: AppColors.line),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(
                          color: AppColors.primary,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: secondaryFilterCount > 0
                      ? const Color(0xFFE3EDE2)
                      : AppColors.surface,
                  shape: StadiumBorder(
                    side: BorderSide(
                      color: secondaryFilterCount > 0
                          ? AppColors.primary
                          : AppColors.line,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _openFilterSheet(provider),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.tune,
                            size: 17,
                            color: secondaryFilterCount > 0
                                ? AppColors.primary
                                : AppColors.ink,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            secondaryFilterCount > 0
                                ? 'Filters ($secondaryFilterCount)'
                                : 'Filters',
                            style: textTheme.labelMedium?.copyWith(
                              color: secondaryFilterCount > 0
                                  ? AppColors.primary
                                  : AppColors.ink,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),

            if (secondaryFilterCount > 0) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (provider.selectedPlantName.isNotEmpty)
                    _ActiveFilterTag(
                      label: provider.selectedPlantName,
                      onRemove: () => provider.setPlantFilter(''),
                    ),
                  if (provider.selectedPeriod != JournalPeriodFilter.all)
                    _ActiveFilterTag(
                      label: provider.selectedPeriod.label,
                      onRemove: () =>
                          provider.setPeriodFilter(JournalPeriodFilter.all),
                    ),
                  if (!provider.newestFirst)
                    _ActiveFilterTag(
                      label: 'Oldest first',
                      onRemove: () => provider.setSortNewestFirst(true),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 16),

            // Empty states or grouped timeline.
            if (provider.entries.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 28),
                child: EmptyView(
                  icon: Icons.menu_book_outlined,
                  message:
                      'Your garden story starts here.\nRecord a new leaf, flower, harvest, or challenge.',
                  action: FilledButton.icon(
                    onPressed: () => _openForm(),
                    icon: const Icon(Icons.add),
                    label: const Text('Create your first entry'),
                  ),
                ),
              )
            else if (filtered.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 28),
                child: EmptyView(
                  icon: Icons.search_off_outlined,
                  message:
                      'No matching entries. Try another search term or clear your filters.',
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
                  padding: const EdgeInsets.only(top: 6, bottom: 10),
                  child: Text(
                    JournalDateFormatter.timelineGroupHeader(group.key),
                    style: textTheme.labelMedium?.copyWith(
                      color: AppColors.muted,
                      fontWeight: FontWeight.w600,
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

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final bool showCheckWhenSelected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    this.showCheckWhenSelected = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.surface,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.line,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected && showCheckWhenSelected) ...[
                const Icon(Icons.check, size: 15, color: AppColors.onPrimary),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: selected ? AppColors.onPrimary : AppColors.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActiveFilterTag extends StatelessWidget {
  final String label;
  final VoidCallback onRemove;

  const _ActiveFilterTag({required this.label, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFE4EFE3),
      shape: const StadiumBorder(
        side: BorderSide(color: AppColors.lineStrong),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 4, 6, 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 4),
            InkWell(
              onTap: onRemove,
              customBorder: const CircleBorder(),
              child: const Icon(
                Icons.close,
                size: 14,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
