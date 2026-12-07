import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/care_task.dart';
import '../providers/plant_care_provider.dart';

class CareStatusSwitch extends StatelessWidget {
  final CareStatusFilter statusFilter;
  final int todoCount;
  final int doneCount;
  final ValueChanged<CareStatusFilter> onSelect;

  const CareStatusSwitch({
    super.key,
    required this.statusFilter,
    required this.todoCount,
    required this.doneCount,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final isDone = statusFilter == CareStatusFilter.completed;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.line.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentItem(
              label: 'To do · $todoCount',
              selected: !isDone,
              onTap: () => onSelect(CareStatusFilter.pending),
            ),
          ),
          Expanded(
            child: _SegmentItem(
              label: 'Done · $doneCount',
              selected: isDone,
              onTap: () => onSelect(CareStatusFilter.completed),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentItem extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: selected ? Border.all(color: AppColors.line) : null,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: selected ? AppColors.ink : AppColors.muted,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
        ),
      ),
    );
  }
}

class CareFilterPanel extends StatelessWidget {
  final PlantCareProvider provider;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onReset;

  const CareFilterPanel({
    super.key,
    required this.provider,
    required this.searchController,
    required this.onSearchChanged,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: searchController,
              decoration: const InputDecoration(
                labelText: 'Cari tugas perawatan',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
              onChanged: onSearchChanged,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (provider.plants.isNotEmpty)
                  SizedBox(
                    width: 200,
                    child: DropdownButtonFormField<int?>(
                      initialValue: provider.selectedPlantId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Tanaman',
                        isDense: true,
                      ),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('Semua tanaman'),
                        ),
                        for (final plant in provider.plants)
                          DropdownMenuItem<int?>(
                            value: plant.id,
                            child: Text(
                              plant.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (value) => provider.setSelectedPlant(value),
                    ),
                  ),
                SizedBox(
                  width: 185,
                  child: DropdownButtonFormField<String>(
                    initialValue: provider.actionFilter,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Tindakan',
                      isDense: true,
                    ),
                    items: [
                      const DropdownMenuItem<String>(
                        value: '',
                        child: Text('Semua jenis'),
                      ),
                      for (final action in CareActionTypes.all)
                        DropdownMenuItem<String>(
                          value: action,
                          child: Text(
                            action,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) => provider.setActionFilter(value ?? ''),
                  ),
                ),
                if (provider.hasActiveFilters)
                  TextButton.icon(
                    onPressed: onReset,
                    icon: const Icon(Icons.clear),
                    label: const Text('Reset filter'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class CareTipCard extends StatelessWidget {
  const CareTipCard({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tip',
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Ketuk lingkaran untuk menyelesaikan tugas. Tahan lama tugas untuk menunda ke besok, atau ketuk kartu untuk edit dan hapus.',
              style: textTheme.bodySmall?.copyWith(color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}
