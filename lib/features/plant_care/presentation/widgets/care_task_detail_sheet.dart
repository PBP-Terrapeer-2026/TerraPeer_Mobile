import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/care_task.dart';
import '../providers/plant_care_provider.dart';
import 'care_formatters.dart';

class CareTaskDetailSheet extends StatefulWidget {
  final CareTask task;
  final String plantName;
  final String plantSpecies;
  final CareWeatherAdvice? weatherAdvice;
  final Future<void> Function() onComplete;
  final Future<void> Function() onUndo;
  final Future<void> Function() onEdit;
  final Future<void> Function()? onSnooze;
  final Future<void> Function() onDelete;

  const CareTaskDetailSheet({
    super.key,
    required this.task,
    required this.plantName,
    required this.plantSpecies,
    this.weatherAdvice,
    required this.onComplete,
    required this.onUndo,
    required this.onEdit,
    this.onSnooze,
    required this.onDelete,
  });

  @override
  State<CareTaskDetailSheet> createState() => _CareTaskDetailSheetState();
}

class _CareTaskDetailSheetState extends State<CareTaskDetailSheet> {
  bool _submitting = false;

  Future<void> _runAction(Future<void> Function() action) async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      await action();
      if (!mounted) return;
      Navigator.of(context).pop();
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _confirmDelete() async {
    if (_submitting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus tugas perawatan?'),
        content: Text(
          widget.task.isPending && widget.task.repeatEvery != null
              ? 'Tugas "${widget.task.title}" dan pengulangannya akan dihentikan. Riwayat yang sudah selesai tetap tersimpan.'
              : 'Tugas "${widget.task.title}" akan dihapus secara permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _runAction(widget.onDelete);
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    final String statusText = task.isCompleted
        ? 'Selesai'
        : (task.isOverdue ? 'Terlambat' : 'Menunggu');
    final Color statusColor = task.isCompleted
        ? colors.primary
        : (task.isOverdue ? colors.error : AppColors.warn);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                statusText,
                style: textTheme.labelMedium?.copyWith(
                  color: statusColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(task.title, style: textTheme.headlineSmall),
            const SizedBox(height: 16),
            _DetailRow(
              icon: Icons.local_florist_outlined,
              label: 'Tanaman',
              value: widget.plantSpecies.isNotEmpty
                  ? '${widget.plantName} (${widget.plantSpecies})'
                  : widget.plantName,
            ),
            _DetailRow(
              icon: Icons.category_outlined,
              label: 'Jenis tindakan',
              value: CareActionTypes.labelOf(task.actionType),
            ),
            _DetailRow(
              icon: Icons.event_outlined,
              label: 'Tanggal jadwal',
              value: formatCareDate(task.dueDate),
            ),
            _DetailRow(
              icon: Icons.repeat,
              label: 'Pengulangan',
              value: task.repeatLabel,
            ),
            if (task.completedAt != null)
              _DetailRow(
                icon: Icons.check_circle_outline,
                label: 'Diselesaikan pada',
                value: formatCareTimestamp(task.completedAt!),
              ),
            if (widget.weatherAdvice != null && task.isPending) ...[
              const SizedBox(height: 4),
              Builder(
                builder: (context) {
                  final advice = widget.weatherAdvice!;
                  final isRain = advice.tone == CareWeatherAdviceTone.rain;
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isRain
                          ? const Color(0xFFE4EEF5)
                          : const Color(0xFFFAF0D7),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isRain
                            ? const Color(0xFFCFE0EC)
                            : const Color(0xFFE5D2A3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isRain
                              ? Icons.umbrella_outlined
                              : Icons.wb_sunny_outlined,
                          size: 18,
                          color: isRain
                              ? const Color(0xFF235270)
                              : AppColors.warn,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            advice.detailMessage,
                            style: textTheme.bodySmall?.copyWith(
                              color: const Color(0xFF355046),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 8),
            Text(
              'Instruksi',
              style: textTheme.labelLarge?.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: 4),
            Text(
              task.instructions.trim().isEmpty
                  ? 'Belum ada instruksi tambahan.'
                  : task.instructions,
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (task.isPending) ...[
                  FilledButton.icon(
                    onPressed: _submitting
                        ? null
                        : () => _runAction(widget.onComplete),
                    icon: const Icon(Icons.check),
                    label: const Text('Tandai selesai'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _submitting
                        ? null
                        : () async {
                            Navigator.of(context).pop();
                            await widget.onEdit();
                          },
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit'),
                  ),
                  if (widget.onSnooze != null)
                    OutlinedButton.icon(
                      onPressed: _submitting
                          ? null
                          : () => _runAction(widget.onSnooze!),
                      icon: const Icon(Icons.snooze_outlined),
                      label: const Text('Tunda besok'),
                    ),
                ] else
                  OutlinedButton.icon(
                    onPressed: _submitting
                        ? null
                        : () => _runAction(widget.onUndo),
                    icon: const Icon(Icons.undo),
                    label: const Text('Batalkan selesai'),
                  ),
                TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: colors.error),
                  onPressed: _submitting ? null : _confirmDelete,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Hapus'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.muted),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: textTheme.labelSmall?.copyWith(color: AppColors.muted),
                ),
                Text(value, style: textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
