import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/care_task.dart';
import '../providers/plant_care_provider.dart';

class CareStatusSwitch extends StatelessWidget {
  final CareStatusFilter statusFilter;
  final int todoCount;
  final int doneCount;
  final int allCount;
  final ValueChanged<CareStatusFilter> onSelect;

  const CareStatusSwitch({
    super.key,
    required this.statusFilter,
    required this.todoCount,
    required this.doneCount,
    required this.allCount,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEAE8D7),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentItem(
              label: 'Belum · $todoCount',
              selected: statusFilter == CareStatusFilter.pending,
              onTap: () => onSelect(CareStatusFilter.pending),
            ),
          ),
          Expanded(
            child: _SegmentItem(
              label: 'Selesai · $doneCount',
              selected: statusFilter == CareStatusFilter.completed,
              onTap: () => onSelect(CareStatusFilter.completed),
            ),
          ),
          Expanded(
            child: _SegmentItem(
              label: 'Semua · $allCount',
              selected: statusFilter == CareStatusFilter.all,
              onTap: () => onSelect(CareStatusFilter.all),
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
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: selected ? Border.all(color: AppColors.line) : null,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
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
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: searchController,
              builder: (context, value, _) {
                return TextField(
                  controller: searchController,
                  decoration: InputDecoration(
                    hintText: 'Cari tugas perawatan...',
                    prefixIcon: const Icon(Icons.search),
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(28),
                      borderSide: const BorderSide(color: AppColors.line),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(28),
                      borderSide: const BorderSide(color: AppColors.line),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(28),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 1.6,
                      ),
                    ),
                    suffixIcon: value.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Hapus pencarian',
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () {
                              searchController.clear();
                              onSearchChanged('');
                            },
                          ),
                  ),
                  onChanged: onSearchChanged,
                );
              },
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (provider.plants.isNotEmpty)
                  SizedBox(
                    width: 170,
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
                  width: 165,
                  child: DropdownButtonFormField<CareTimeFilter>(
                    initialValue: provider.timeFilter,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Waktu',
                      isDense: true,
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: CareTimeFilter.all,
                        child: Text('Semua tanggal'),
                      ),
                      DropdownMenuItem(
                        value: CareTimeFilter.today,
                        child: Text('Hari ini'),
                      ),
                      DropdownMenuItem(
                        value: CareTimeFilter.upcoming,
                        child: Text('Mendatang'),
                      ),
                    ],
                    onChanged: (value) =>
                        provider.setTimeFilter(value ?? CareTimeFilter.all),
                  ),
                ),
                SizedBox(
                  width: 175,
                  child: DropdownButtonFormField<String>(
                    initialValue: provider.actionFilter,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Jenis tindakan',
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
                            CareActionTypes.labelOf(action),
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
                    icon: const Icon(Icons.clear, size: 18),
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
              'Tips',
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Ketuk lingkaran untuk menyelesaikan. Tahan lama tugas untuk tunda ke besok, atau ketuk untuk edit dan hapus.',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.muted,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
