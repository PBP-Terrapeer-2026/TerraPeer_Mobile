import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/journal_evaluation.dart';
import '../providers/garden_journal_provider.dart';

class JournalEvaluationPage extends StatefulWidget {
  final GardenJournalProvider provider;

  const JournalEvaluationPage({super.key, required this.provider});

  @override
  State<JournalEvaluationPage> createState() => _JournalEvaluationPageState();
}

class _JournalEvaluationPageState extends State<JournalEvaluationPage> {
  late final List<_MonthOption> _monthOptions;
  late String _selectedMonth;
  JournalEvaluation? _evaluation;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _monthOptions = _buildMonthOptions();
    _selectedMonth = _monthOptions.first.value;
    _load();
  }

  List<_MonthOption> _buildMonthOptions() {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    final now = DateTime.now();
    var cursor = DateTime(now.year, now.month, 1);
    final options = <_MonthOption>[];
    for (var i = 0; i < 12; i++) {
      final m = cursor.month.toString().padLeft(2, '0');
      options.add(
        _MonthOption(
          value: '${cursor.year}-$m',
          label: '${months[cursor.month - 1]} ${cursor.year}',
        ),
      );
      cursor = DateTime(cursor.year, cursor.month - 1, 1);
    }
    return options;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.provider.loadEvaluation(_selectedMonth);
      if (!mounted) return;
      setState(() {
        _evaluation = data;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat evaluasi bulanan.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Garden Evaluation')),
      body: SafeArea(
        child: _loading
            ? const LoadingView(message: 'Menyiapkan evaluasi bulanan...')
            : _error != null
            ? ErrorView(message: _error!, onRetry: _load)
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(
                      'GARDEN EVALUATION',
                      style: textTheme.labelSmall?.copyWith(
                        letterSpacing: 1.1,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_evaluation!.monthLabel}, in review',
                      style: textTheme.headlineSmall?.copyWith(
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedMonth,
                      decoration: const InputDecoration(
                        labelText: 'Select evaluation month',
                        prefixIcon: Icon(Icons.calendar_month_outlined),
                      ),
                      items: [
                        for (final opt in _monthOptions)
                          DropdownMenuItem(
                            value: opt.value,
                            child: Text(opt.label),
                          ),
                      ],
                      onChanged: (value) {
                        if (value == null || value == _selectedMonth) return;
                        setState(() => _selectedMonth = value);
                        _load();
                      },
                    ),
                    const SizedBox(height: 16),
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
                                label: 'Journal entries',
                                value: '${_evaluation!.totalEntries}',
                                color: AppColors.primary,
                              ),
                            ),
                            SizedBox(
                              width: cardWidth,
                              child: _EvalStatCard(
                                label: 'Harvest entries',
                                value: '${_evaluation!.harvestCount}',
                                color: AppColors.clay,
                              ),
                            ),
                            SizedBox(
                              width: cardWidth,
                              child: _EvalStatCard(
                                label: 'Plants recorded',
                                value: '${_evaluation!.plantCount}',
                                color: AppColors.moss,
                              ),
                            ),
                            SizedBox(
                              width: cardWidth,
                              child: _EvalStatCard(
                                label: 'Problem entries',
                                value: '${_evaluation!.problemCount}',
                                color: AppColors.danger,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Journal activity by week',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 12),
                            if (_evaluation!.totalEntries == 0)
                              Text(
                                'No journal entries were recorded this month.',
                                style: textTheme.bodyMedium?.copyWith(
                                  color: AppColors.muted,
                                ),
                              )
                            else
                              for (final week in _evaluation!.weeklyActivity)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(week.label),
                                          Text(
                                            '${week.count} entries',
                                            style: textTheme.bodySmall
                                                ?.copyWith(
                                                  color: AppColors.muted,
                                                ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: LinearProgressIndicator(
                                          value: week.barPercent / 100,
                                          minHeight: 8,
                                          backgroundColor: AppColors.paper,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                          ],
                        ),
                      ),
                    ),
                    if (_evaluation!.plantSummary.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'By plant',
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 10),
                              for (final p in _evaluation!.plantSummary)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 5,
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          p.plantName,
                                          style: textTheme.bodyMedium?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Flexible(
                                        child: Text(
                                          '${p.entryCount} entries · ${p.harvestCount} harvest · ${p.issueCount} issue',
                                          textAlign: TextAlign.end,
                                          style: textTheme.bodySmall?.copyWith(
                                            color: AppColors.muted,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    _InsightCard(
                      title: 'What went well',
                      items: _evaluation!.whatWentWell,
                      icon: Icons.check_circle_outline,
                      accent: AppColors.primary,
                    ),
                    const SizedBox(height: 12),
                    _InsightCard(
                      title: 'Suggestions for next month',
                      items: _evaluation!.nextMonthSuggestions,
                      icon: Icons.lightbulb_outline,
                      accent: AppColors.warn,
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _MonthOption {
  final String value;
  final String label;
  const _MonthOption({required this.value, required this.label});
}

class _EvalStatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _EvalStatCard({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              value,
              style: textTheme.headlineSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: textTheme.bodySmall?.copyWith(color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  final String title;
  final List<String> items;
  final IconData icon;
  final Color accent;

  const _InsightCard({
    required this.title,
    required this.items,
    required this.icon,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: accent),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            for (final line in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('• $line', style: textTheme.bodyMedium),
              ),
          ],
        ),
      ),
    );
  }
}
