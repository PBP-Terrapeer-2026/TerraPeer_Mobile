import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/journal_entry.dart';
import 'journal_style.dart';

class JournalTimelineCard extends StatelessWidget {
  final JournalEntry entry;
  final bool isFirst;
  final bool isLast;
  final bool isBusy;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const JournalTimelineCard({
    super.key,
    required this.entry,
    required this.isFirst,
    required this.isLast,
    required this.isBusy,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final style = JournalEventStyle.of(entry.entryType);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 36,
            child: Column(
              children: [
                const SizedBox(height: 6),
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: style.circleBackground,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(style.icon, size: 17, color: style.foreground),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: Container(
                    width: 1.5,
                    color: AppColors.line,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.line),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0A1B4032),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: isBusy ? null : onTap,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Entry type, plant name, and compact actions.
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  entry.entryType.label.toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.labelSmall?.copyWith(
                                    color: style.foreground,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.7,
                                  ),
                                ),
                              ),
                              Flexible(
                                child: Text(
                                  entry.plantName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.end,
                                  style: textTheme.labelSmall?.copyWith(
                                    color: AppColors.muted,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 2),
                              if (isBusy)
                                const Padding(
                                  padding: EdgeInsets.all(6),
                                  child: SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                )
                              else
                                PopupMenuButton<String>(
                                  tooltip: 'Entry actions',
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 28,
                                    minHeight: 28,
                                  ),
                                  iconSize: 18,
                                  icon: const Icon(
                                    Icons.more_horiz,
                                    color: AppColors.muted,
                                  ),
                                  onSelected: (value) {
                                    if (value == 'edit') onEdit();
                                    if (value == 'delete') onDelete();
                                  },
                                  itemBuilder: (context) => const [
                                    PopupMenuItem(
                                      value: 'edit',
                                      child: ListTile(
                                        contentPadding: EdgeInsets.zero,
                                        leading: Icon(Icons.edit_outlined),
                                        title: Text('Edit entry'),
                                      ),
                                    ),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: ListTile(
                                        contentPadding: EdgeInsets.zero,
                                        leading: Icon(
                                          Icons.delete_outline,
                                          color: AppColors.danger,
                                        ),
                                        title: Text(
                                          'Delete entry',
                                          style: TextStyle(
                                            color: AppColors.danger,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),

                          // Entry title.
                          Text(
                            entry.title,
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 4),

                          // Entry notes.
                          Text(
                            entry.notes,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.muted,
                              height: 1.38,
                            ),
                          ),
                          if (entry.formattedHarvest.isNotEmpty ||
                              entry.displayWeather.isNotEmpty ||
                              entry.condition != null) ...[
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                if (entry.formattedHarvest.isNotEmpty)
                                  _JournalBadge(
                                    icon: Icons.grass_outlined,
                                    label: entry.formattedHarvest,
                                    background: const Color(0xFFF3E8D2),
                                    foreground: const Color(0xFF8B6220),
                                  ),
                                if (entry.displayWeather.isNotEmpty)
                                  _JournalBadge(
                                    icon: journalWeatherIcon(
                                      entry.weatherCondition,
                                    ),
                                    label: entry.displayWeather,
                                    background: const Color(0xFFEAEAE0),
                                    foreground: AppColors.ink,
                                  ),
                                if (entry.condition != null)
                                  _JournalBadge(
                                    icon: Icons.spa_outlined,
                                    label: entry.condition!.label,
                                    background:
                                        entry.condition ==
                                            JournalPlantCondition.normal
                                        ? const Color(0xFFE4EFE3)
                                        : const Color(0xFFF9E5E1),
                                    foreground:
                                        entry.condition ==
                                            JournalPlantCondition.normal
                                        ? AppColors.primary
                                        : AppColors.danger,
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _JournalBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;

  const _JournalBadge({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foreground),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              softWrap: true,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
