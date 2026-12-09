import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/care_task.dart';
import 'care_formatters.dart';

enum CareRepeatMode {
  once('Sekali'),
  daily('Harian'),
  custom('Tiap N hari'),
  weekly('Mingguan');

  final String label;
  const CareRepeatMode(this.label);
}

class CareFieldLabel extends StatelessWidget {
  final String text;
  final bool requiredField;

  const CareFieldLabel(this.text, {super.key, this.requiredField = false});

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelLarge?.copyWith(
          color: AppColors.ink,
          fontWeight: FontWeight.w600,
        );
    if (!requiredField) {
      return Text(text, style: style);
    }
    return Text.rich(
      TextSpan(
        text: '$text ',
        style: style,
        children: const [
          TextSpan(
            text: '*',
            style: TextStyle(color: AppColors.danger),
          ),
        ],
      ),
    );
  }
}

class CareActionTypeGrid extends StatelessWidget {
  final String selectedAction;
  final ValueChanged<String> onSelect;

  const CareActionTypeGrid({
    super.key,
    required this.selectedAction,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth = (constraints.maxWidth - 10) / 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final action in CareActionTypes.all)
              _ActionTypeOption(
                action: action,
                width: itemWidth,
                selected: selectedAction == action,
                visual: CareActionVisual.from(action, colors),
                textTheme: textTheme,
                colors: colors,
                onTap: () => onSelect(action),
              ),
          ],
        );
      },
    );
  }
}

class _ActionTypeOption extends StatefulWidget {
  final String action;
  final double width;
  final bool selected;
  final CareActionVisual visual;
  final TextTheme textTheme;
  final ColorScheme colors;
  final VoidCallback onTap;

  const _ActionTypeOption({
    required this.action,
    required this.width,
    required this.selected,
    required this.visual,
    required this.textTheme,
    required this.colors,
    required this.onTap,
  });

  @override
  State<_ActionTypeOption> createState() => _ActionTypeOptionState();
}

class _ActionTypeOptionState extends State<_ActionTypeOption> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final scale = _pressed ? 0.97 : (_hovered ? 1.02 : 1.0);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: scale,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOutCubic,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onHighlightChanged: (active) => setState(() => _pressed = active),
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            width: widget.width,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: widget.selected
                  ? const Color(0xFFE3EDE2)
                  : (_hovered ? const Color(0xFFF9F6E8) : AppColors.surface),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: widget.selected
                    ? widget.colors.primary
                    : (_hovered ? AppColors.lineStrong : AppColors.line),
                width: widget.selected ? 1.5 : 1,
              ),
              boxShadow: (_hovered && !widget.selected)
                  ? [
                      BoxShadow(
                        color: AppColors.ink.withValues(alpha: 0.06),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : const [],
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: widget.visual.background,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    widget.visual.icon,
                    size: 16,
                    color: widget.visual.foreground,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        CareActionTypes.labelOf(widget.action),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: widget.textTheme.labelLarge?.copyWith(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        CareActionTypes.descriptionOf(widget.action),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: widget.textTheme.labelSmall?.copyWith(
                          color: AppColors.muted,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CareRepeatModeSelector extends StatelessWidget {
  final CareRepeatMode selected;
  final ValueChanged<CareRepeatMode>? onSelect;

  const CareRepeatModeSelector({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEAE8D7),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          for (final mode in CareRepeatMode.values)
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: onSelect == null ? null : () => onSelect!(mode),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(
                    vertical: 9,
                    horizontal: 4,
                  ),
                  decoration: BoxDecoration(
                    color: selected == mode
                        ? AppColors.surface
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(18),
                    border: selected == mode
                        ? Border.all(color: AppColors.line)
                        : null,
                    boxShadow: selected == mode
                        ? [
                            BoxShadow(
                              color: AppColors.ink.withValues(alpha: 0.06),
                              blurRadius: 4,
                              offset: const Offset(0, 1),
                            ),
                          ]
                        : const [],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    mode.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.copyWith(
                      color:
                          selected == mode ? AppColors.ink : AppColors.muted,
                      fontWeight: selected == mode
                          ? FontWeight.w600
                          : FontWeight.w400,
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

class CareFinishedPlantsNote extends StatelessWidget {
  const CareFinishedPlantsNote({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFE4EEF5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFCFE0EC)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, size: 18, color: AppColors.ink),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Tanaman berstatus Selesai tidak muncul di daftar ini. Tugas berulang otomatis berhenti membuat jadwal baru setelah tanaman selesai.',
              style: textTheme.bodySmall?.copyWith(
                color: const Color(0xFF355046),
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CareFormErrorBanner extends StatelessWidget {
  final String message;

  const CareFormErrorBanner({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.error.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.error.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: colors.error),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: colors.error),
            ),
          ),
        ],
      ),
    );
  }
}
