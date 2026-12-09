import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/journal_evaluation.dart';
import '../providers/garden_journal_provider.dart';
import '../widgets/journal_style.dart';

class JournalEvaluationPage extends StatefulWidget {
  final GardenJournalProvider provider;

  const JournalEvaluationPage({super.key, required this.provider});

  @override
  State<JournalEvaluationPage> createState() => _JournalEvaluationPageState();
}

class _JournalEvaluationPageState extends State<JournalEvaluationPage> {
  late DateTime _selectedMonthDate;
  JournalEvaluation? _evaluation;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonthDate = DateTime(now.year, now.month, 1);
    _load();
  }

  String get _selectedMonthParam {
    final m = _selectedMonthDate.month.toString().padLeft(2, '0');
    return '${_selectedMonthDate.year}-$m';
  }

  bool get _isCurrentMonth {
    final now = DateTime.now();
    return _selectedMonthDate.year == now.year &&
        _selectedMonthDate.month == now.month;
  }

  void _stepMonth(int delta) {
    final next = DateTime(
      _selectedMonthDate.year,
      _selectedMonthDate.month + delta,
      1,
    );
    final now = DateTime.now();
    final current = DateTime(now.year, now.month, 1);
    if (next.isAfter(current)) return;

    setState(() => _selectedMonthDate = next);
    _load();
  }

  Future<void> _pickMonth() async {
    final now = DateTime.now();
    final options = <DateTime>[];
    var cursor = DateTime(now.year, now.month, 1);
    for (var i = 0; i < 12; i++) {
      options.add(cursor);
      cursor = DateTime(cursor.year, cursor.month - 1, 1);
    }

    final chosen = await showModalBottomSheet<DateTime>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Select evaluation month',
                  style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: options.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 4),
                    itemBuilder: (context, index) {
                      final month = options[index];
                      final selected =
                          month.year == _selectedMonthDate.year &&
                          month.month == _selectedMonthDate.month;
                      return ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        tileColor: selected ? const Color(0xFFE4EFE3) : null,
                        title: Text(
                          JournalDateFormatter.monthYear(month),
                          style: TextStyle(
                            color: AppColors.ink,
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                        trailing: selected
                            ? const Icon(Icons.check, color: AppColors.primary)
                            : null,
                        onTap: () => Navigator.pop(sheetContext, month),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (chosen == null || !mounted) return;
    if (chosen.year == _selectedMonthDate.year &&
        chosen.month == _selectedMonthDate.month) {
      return;
    }

    setState(() => _selectedMonthDate = chosen);
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.provider.loadEvaluation(_selectedMonthParam);
      if (!mounted) return;
      setState(() {
        _evaluation = data;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load monthly evaluation.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final serifSectionStyle = textTheme.headlineSmall?.copyWith(
      fontSize: 20,
      color: AppColors.ink,
      fontWeight: FontWeight.w700,
    );

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(
        backgroundColor: AppColors.paper,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back, color: AppColors.ink),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Monthly evaluation',
          style: textTheme.headlineSmall?.copyWith(
            color: AppColors.ink,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: _loading
            ? const LoadingView(message: 'Preparing monthly evaluation...')
            : _error != null
            ? ErrorView(message: _error!, onRetry: _load)
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                  children: [
                    // Month navigator pill.
                    _MonthNavigatorBar(
                      label: '${_evaluation!.monthLabel} summary',
                      canGoNext: !_isCurrentMonth,
                      onPrevious: () => _stepMonth(-1),
                      onNext: () => _stepMonth(1),
                      onTapLabel: _pickMonth,
                    ),
                    const SizedBox(height: 16),

                    // 2x2 stat cards.
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final cardWidth = (constraints.maxWidth - 10) / 2;
                        return Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            SizedBox(
                              width: cardWidth,
                              child: _EvalStatCard(
                                label: 'Entries',
                                value: '${_evaluation!.totalEntries}',
                                icon: Icons.menu_book_outlined,
                                iconBg: const Color(0xFFDCEBDC),
                                iconColor: AppColors.primary,
                              ),
                            ),
                            SizedBox(
                              width: cardWidth,
                              child: _EvalStatCard(
                                label: 'Harvests',
                                value: '${_evaluation!.harvestCount}',
                                icon: Icons.shopping_basket_outlined,
                                iconBg: const Color(0xFFF3E8D2),
                                iconColor: const Color(0xFF8B6220),
                              ),
                            ),
                            SizedBox(
                              width: cardWidth,
                              child: _EvalStatCard(
                                label: 'Plants',
                                value: '${_evaluation!.plantCount}',
                                icon: Icons.eco_outlined,
                                iconBg: const Color(0xFFDCEBE4),
                                iconColor: AppColors.primary,
                              ),
                            ),
                            SizedBox(
                              width: cardWidth,
                              child: _EvalStatCard(
                                label: 'Issues',
                                value: '${_evaluation!.problemCount}',
                                icon: Icons.bug_report_outlined,
                                iconBg: const Color(0xFFFADBD8),
                                iconColor: AppColors.danger,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 16),

                    // Weekly activity card.
                    _SurfaceCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Activity by week', style: serifSectionStyle),
                          const SizedBox(height: 14),
                          if (_evaluation!.totalEntries == 0)
                            Text(
                              'No journal entries were recorded this month.',
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.muted,
                              ),
                            )
                          else
                            for (
                              var i = 0;
                              i < _evaluation!.weeklyActivity.length;
                              i++
                            ) ...[
                              _WeeklyBarRow(
                                week: _evaluation!.weeklyActivity[i],
                              ),
                              if (i < _evaluation!.weeklyActivity.length - 1)
                                const SizedBox(height: 12),
                            ],
                        ],
                      ),
                    ),

                    // By plant summary table card.
                    if (_evaluation!.plantSummary.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      _SurfaceCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('By plant', style: serifSectionStyle),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  flex: 5,
                                  child: Text(
                                    'Plant',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: AppColors.muted,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerRight,
                                    child: Text(
                                      'Entries',
                                      textAlign: TextAlign.right,
                                      style: textTheme.bodySmall?.copyWith(
                                        color: AppColors.muted,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerRight,
                                    child: Text(
                                      'Harvests',
                                      textAlign: TextAlign.right,
                                      style: textTheme.bodySmall?.copyWith(
                                        color: AppColors.muted,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerRight,
                                    child: Text(
                                      'Issues',
                                      textAlign: TextAlign.right,
                                      style: textTheme.bodySmall?.copyWith(
                                        color: AppColors.muted,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const Divider(color: AppColors.line, height: 20),
                            for (
                              var i = 0;
                              i < _evaluation!.plantSummary.length;
                              i++
                            ) ...[
                              _PlantSummaryRow(
                                summary: _evaluation!.plantSummary[i],
                              ),
                              if (i < _evaluation!.plantSummary.length - 1)
                                const Divider(
                                  color: AppColors.line,
                                  height: 22,
                                ),
                            ],
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 14),
                    _InsightCard(
                      title: 'Highlights',
                      items: _evaluation!.whatWentWell,
                      icon: Icons.auto_awesome,
                      background: const Color(0xFFDFEBDC),
                      accent: AppColors.primary,
                    ),
                    const SizedBox(height: 12),
                    _InsightCard(
                      title: "Next month's suggestions",
                      items: _evaluation!.nextMonthSuggestions,
                      icon: Icons.info_outline,
                      background: const Color(0xFFF6EBD1),
                      accent: const Color(0xFF8B6220),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _MonthNavigatorBar extends StatelessWidget {
  final String label;
  final bool canGoNext;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onTapLabel;

  const _MonthNavigatorBar({
    required this.label,
    required this.canGoNext,
    required this.onPrevious,
    required this.onNext,
    required this.onTapLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.line),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A1B4032),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          _MonthStepButton(
            tooltip: 'Previous month',
            icon: Icons.chevron_left,
            onTap: onPrevious,
          ),
          Expanded(
            child: InkWell(
              onTap: onTapLabel,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
          _MonthStepButton(
            tooltip: 'Next month',
            icon: Icons.chevron_right,
            onTap: canGoNext ? onNext : null,
          ),
        ],
      ),
    );
  }
}

class _MonthStepButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback? onTap;

  const _MonthStepButton({
    required this.tooltip,
    required this.icon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: enabled ? const Color(0xFFEDE8D5) : const Color(0xFFF3EFE2),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(
              icon,
              size: 20,
              color: enabled
                  ? AppColors.ink
                  : AppColors.muted.withValues(alpha: 0.4),
            ),
          ),
        ),
      ),
    );
  }
}

class _SurfaceCard extends StatelessWidget {
  final Widget child;

  const _SurfaceCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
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
      child: child,
    );
  }
}

class _EvalStatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;

  const _EvalStatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A1B4032),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 22, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  style: textTheme.titleLarge?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(color: AppColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WeeklyBarRow extends StatelessWidget {
  final JournalWeekActivity week;

  const _WeeklyBarRow({required this.week});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final countText = week.count == 1 ? '1 entry' : '${week.count} entries';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              week.label,
              style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
            ),
            Text(
              countText,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: (week.barPercent.clamp(0, 100)) / 100,
            minHeight: 8,
            backgroundColor: const Color(0xFFEFECE0),
            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
          ),
        ),
      ],
    );
  }
}

class _PlantSummaryRow extends StatelessWidget {
  final JournalPlantSummary summary;

  const _PlantSummaryRow({required this.summary});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          flex: 5,
          child: Text(
            summary.plantName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Expanded(
          flex: 2,
          child: Text(
            '${summary.entryCount}',
            textAlign: TextAlign.right,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          flex: 2,
          child: Text(
            '${summary.harvestCount}',
            textAlign: TextAlign.right,
            style: textTheme.bodyMedium?.copyWith(
              color: summary.harvestCount > 0
                  ? const Color(0xFF8B6220)
                  : AppColors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          flex: 2,
          child: Text(
            '${summary.issueCount}',
            textAlign: TextAlign.right,
            style: textTheme.bodyMedium?.copyWith(
              color: summary.issueCount > 0
                  ? AppColors.danger
                  : AppColors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _InsightCard extends StatelessWidget {
  final String title;
  final List<String> items;
  final IconData icon;
  final Color background;
  final Color accent;

  const _InsightCard({
    required this.title,
    required this.items,
    required this.icon,
    required this.background,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: textTheme.headlineSmall?.copyWith(
                    fontSize: 18,
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < items.length; i++) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 7),
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    items[i],
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.ink.withValues(alpha: 0.9),
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
            if (i < items.length - 1) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}
