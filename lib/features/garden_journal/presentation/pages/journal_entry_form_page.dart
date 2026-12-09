import 'package:flutter/material.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/journal_entry.dart';
import '../../domain/entities/journal_plant.dart';
import '../providers/garden_journal_provider.dart';
import '../widgets/journal_style.dart';

class JournalEntryFormPage extends StatefulWidget {
  final GardenJournalProvider provider;
  final JournalEntry? existingEntry;

  const JournalEntryFormPage({
    super.key,
    required this.provider,
    this.existingEntry,
  });

  bool get isEditing => existingEntry != null;

  @override
  State<JournalEntryFormPage> createState() => _JournalEntryFormPageState();
}

class _JournalEntryFormPageState extends State<JournalEntryFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _notesController;
  late final TextEditingController _harvestQtyController;
  late final TextEditingController _harvestUnitController;

  JournalPlant? _selectedPlant;
  late DateTime _selectedDate;
  late JournalEntryType _selectedType;
  JournalPlantCondition? _selectedCondition;
  JournalWeatherCondition? _weatherCondition;
  String _weatherSummary = '';
  String? _spaceNameOverride;
  int _weatherRequestId = 0;
  int _weatherEditRevision = 0;

  bool _submitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingEntry;
    final plants = widget.provider.plants;

    if (existing != null) {
      _selectedPlant = plants.cast<JournalPlant?>().firstWhere(
        (p) => p?.id == existing.plantId,
        orElse: () => existing.plantId != null
            ? JournalPlant(
                id: existing.plantId!,
                name: existing.plantName,
                speciesName: existing.plantSpecies,
                growthStage: existing.plantStage,
                status: 'active',
              )
            : null,
      );
      _selectedDate = existing.entryDate;
      _selectedType = existing.entryType;
      _selectedCondition = existing.condition;
      _weatherCondition = existing.weatherCondition;
      _weatherSummary = existing.weatherSummary;
      _titleController = TextEditingController(text: existing.title);
      _notesController = TextEditingController(text: existing.notes);
      _harvestQtyController = TextEditingController(
        text: existing.harvestQuantity != null
            ? existing.harvestQuantity!
                  .toStringAsFixed(2)
                  .replaceFirst(RegExp(r'\.?0+$'), '')
            : '',
      );
      _harvestUnitController = TextEditingController(
        text: existing.harvestUnit,
      );
    } else {
      _selectedPlant = plants.isNotEmpty ? plants.first : null;
      final now = DateTime.now();
      _selectedDate = DateTime(now.year, now.month, now.day);
      _selectedType = JournalEntryType.growth;
      _selectedCondition = JournalPlantCondition.normal;
      _titleController = TextEditingController();
      _notesController = TextEditingController();
      _harvestQtyController = TextEditingController();
      _harvestUnitController = TextEditingController();
      if (_selectedPlant != null) {
        _loadWeatherForPlant(_selectedPlant!.id, applySnapshot: true);
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    _harvestQtyController.dispose();
    _harvestUnitController.dispose();
    super.dispose();
  }

  Future<void> _loadWeatherForPlant(
    int plantId, {
    bool applySnapshot = false,
  }) async {
    final requestId = ++_weatherRequestId;
    final editRevision = _weatherEditRevision;

    final snapshot = await widget.provider.loadPlantWeather(plantId);

    if (!mounted ||
        requestId != _weatherRequestId ||
        editRevision != _weatherEditRevision ||
        _selectedPlant?.id != plantId) {
      return;
    }

    if (snapshot == null) return;

    setState(() {
      if (snapshot.spaceName != null && snapshot.spaceName!.isNotEmpty) {
        _spaceNameOverride = snapshot.spaceName;
      }

      if (applySnapshot && snapshot.summaryText.isNotEmpty) {
        _weatherCondition = snapshot.condition;
        _weatherSummary = snapshot.summaryText;
      }
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = DateTime(picked.year, picked.month, picked.day);
      });
    }
  }

  Future<void> _pickPlant() async {
    final plants = widget.provider.plants;
    if (plants.isEmpty) return;

    final chosen = await showModalBottomSheet<JournalPlant>(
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
                  'Choose a plant',
                  style: Theme.of(sheetContext).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: plants.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (context, index) {
                      final plant = plants[index];
                      final selected = plant.id == _selectedPlant?.id;
                      return ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: selected
                                ? AppColors.primary
                                : AppColors.line,
                          ),
                        ),
                        tileColor: selected
                            ? const Color(0xFFE8F1E6)
                            : AppColors.surface,
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEBE4CB),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.local_florist_outlined,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          plant.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(plant.subtitle),
                        trailing: selected
                            ? const Icon(
                                Icons.check_circle,
                                color: AppColors.primary,
                              )
                            : null,
                        onTap: () => Navigator.pop(sheetContext, plant),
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

    setState(() {
      _weatherRequestId++;
      _selectedPlant = chosen;
      _spaceNameOverride = chosen.spaceName;
      _weatherCondition = null;
      _weatherSummary = '';
    });

    await _loadWeatherForPlant(chosen.id, applySnapshot: true);
  }

  Future<void> _editWeatherSnapshot() async {
    var tempCondition = _weatherCondition;
    final noteController = TextEditingController(text: _weatherSummary);

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  4,
                  20,
                  MediaQuery.viewInsetsOf(sheetContext).bottom + 20,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Weather snapshot',
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Not recorded'),
                          selected: tempCondition == null,
                          onSelected: (_) => setModalState(() {
                            tempCondition = null;
                            noteController.clear();
                          }),
                        ),
                        for (final item in JournalWeatherCondition.values)
                          ChoiceChip(
                            label: Text(item.label),
                            selected: tempCondition == item,
                            onSelected: (_) => setModalState(() {
                              tempCondition = item;

                              if (noteController.text.trim().isEmpty ||
                                  JournalWeatherCondition.values.any(
                                    (c) =>
                                        c.label == noteController.text.trim(),
                                  )) {
                                noteController.text = item.label;
                              }
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: noteController,
                      decoration: const InputDecoration(
                        labelText: 'Weather summary',
                        hintText: 'e.g. 31° · Sunny',
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => Navigator.pop(sheetContext, true),
                        child: const Text('Apply weather'),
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

    if (confirmed == true && mounted) {
      setState(() {
        _weatherEditRevision++;
        _weatherCondition = tempCondition;
        _weatherSummary = noteController.text.trim();
      });
    }
    noteController.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    FocusScope.of(context).unfocus();
    setState(() => _errorMessage = null);

    if (_selectedPlant == null) {
      setState(() {
        _errorMessage = 'Please select a plant from your My Plants collection.';
      });
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    double? harvestQty;
    if (_selectedType == JournalEntryType.harvest) {
      harvestQty = double.tryParse(_harvestQtyController.text.trim());
    }

    final weatherText = _weatherSummary.trim();

    final draft = JournalEntryDraft(
      plantId: _selectedPlant!.id,
      entryDate: _selectedDate,
      entryType: _selectedType,
      title: _titleController.text.trim(),
      notes: _notesController.text.trim(),
      condition: _selectedCondition,
      harvestQuantity: harvestQty,
      harvestUnit: _selectedType == JournalEntryType.harvest
          ? _harvestUnitController.text.trim()
          : '',
      weatherCondition: _weatherCondition,
      weatherSummary: weatherText,
    );

    setState(() => _submitting = true);
    try {
      if (widget.isEditing) {
        await widget.provider.updateEntry(widget.existingEntry!.id, draft);
      } else {
        await widget.provider.createEntry(draft);
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Failed to save journal entry.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final plant = _selectedPlant;
    final plantSubtitle = plant == null
        ? 'Add a plant in My Plants first'
        : ((_spaceNameOverride != null && _spaceNameOverride!.isNotEmpty)
              ? '$_spaceNameOverride · ${plant.stageLabel}'
              : plant.subtitle);

    final weatherDisplay = _weatherSummary.trim().isNotEmpty
        ? _weatherSummary.trim()
        : (_weatherCondition?.label ?? 'Add weather details');

    return Scaffold(
      backgroundColor: AppColors.paper,
      body: SafeArea(
        child: Column(
          children: [
            // Custom modal-style top bar matching the mockup
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  _CloseCircleButton(onTap: () => Navigator.pop(context)),
                  Expanded(
                    child: Text(
                      widget.isEditing
                          ? 'Edit journal entry'
                          : 'New journal entry',
                      textAlign: TextAlign.center,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 40),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_errorMessage != null)
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF9E2DF),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppColors.danger.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Text(
                            _errorMessage!,
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.danger,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),

                      // Plant Selector Card
                      _PlantSelectorCard(
                        plantName: plant?.name ?? 'No plant selected',
                        subtitle: plantSubtitle,
                        canChange: widget.provider.plants.isNotEmpty,
                        onChange: _pickPlant,
                      ),
                      const SizedBox(height: 18),

                      // Date
                      const _SectionLabel('Date'),
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: _pickDate,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.lineStrong),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.calendar_today_outlined,
                                size: 20,
                                color: AppColors.muted,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                JournalDateFormatter.pickerDate(_selectedDate),
                                style: textTheme.bodyLarge?.copyWith(
                                  color: AppColors.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // What happened?
                      const _SectionLabel('What happened?'),
                      const SizedBox(height: 10),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          const spacing = 10.0;
                          final tileWidth =
                              (constraints.maxWidth - spacing * 2) / 3;
                          return Wrap(
                            spacing: spacing,
                            runSpacing: spacing,
                            children: [
                              for (final type in JournalEntryType.values)
                                SizedBox(
                                  width: tileWidth,
                                  child: _EventOptionCard(
                                    type: type,
                                    selected: _selectedType == type,
                                    onTap: () =>
                                        setState(() => _selectedType = type),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 18),

                      // Title
                      const _SectionLabel('Title'),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _titleController,
                        textInputAction: TextInputAction.next,
                        decoration: _inputDecoration('Fruits turning orange'),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter a title.';
                          }
                          return null;
                        },
                      ),

                      // Conditional Harvest Details
                      if (_selectedType == JournalEntryType.harvest) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.line),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Harvest details',
                                style: textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextFormField(
                                      controller: _harvestQtyController,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                      decoration: _inputDecoration('e.g. 140')
                                          .copyWith(labelText: 'Quantity *'),
                                      validator: (value) {
                                        if (_selectedType !=
                                            JournalEntryType.harvest) {
                                          return null;
                                        }
                                        final parsed = double.tryParse(
                                          (value ?? '').trim(),
                                        );
                                        if (parsed == null || parsed < 0) {
                                          return 'Enter valid quantity';
                                        }
                                        return null;
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: TextFormField(
                                      controller: _harvestUnitController,
                                      decoration: _inputDecoration('grams, pcs')
                                          .copyWith(labelText: 'Unit'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),

                      // Condition chips
                      const _SectionLabel('Condition'),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final cond in JournalPlantCondition.values)
                            _ConditionChip(
                              label: cond.label,
                              selected: _selectedCondition == cond,
                              onTap: () => setState(() {
                                _selectedCondition = _selectedCondition == cond
                                    ? null
                                    : cond;
                              }),
                            ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Notes
                      const _SectionLabel('Notes'),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _notesController,
                        minLines: 4,
                        maxLines: 6,
                        decoration: _inputDecoration(
                          'Two tomatoes turning orange. Leaves look healthy.',
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter your notes.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),

                      // Weather snapshot banner
                      _WeatherSnapshotBanner(
                        icon: journalWeatherIcon(_weatherCondition),
                        summary: weatherDisplay,
                        hasWeather:
                            _weatherCondition != null ||
                            _weatherSummary.trim().isNotEmpty,
                        onTap: _editWeatherSnapshot,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          color: AppColors.paper,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: FilledButton(
            onPressed: _submitting ? null : _submit,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
              shape: const StadiumBorder(),
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
            ),
            child: _submitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: AppColors.onPrimary,
                    ),
                  )
                : Text(
                    widget.isEditing ? 'Save changes' : 'Save entry',
                    style: textTheme.titleMedium?.copyWith(
                      color: AppColors.onPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.muted),
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.lineStrong),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.lineStrong),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.8),
      ),
    );
  }
}

class _CloseCircleButton extends StatelessWidget {
  final VoidCallback onTap;

  const _CloseCircleButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.surface,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.lineStrong),
        ),
        child: const Icon(Icons.close, size: 20, color: AppColors.ink),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.titleSmall
          ?.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700),
    );
  }
}

class _PlantSelectorCard extends StatelessWidget {
  final String plantName;
  final String subtitle;
  final bool canChange;
  final VoidCallback onChange;

  const _PlantSelectorCard({
    required this.plantName,
    required this.subtitle,
    required this.canChange,
    required this.onChange,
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
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFFEAE2C9),
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  plantName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(color: AppColors.muted),
                ),
              ],
            ),
          ),
          if (canChange)
            TextButton(
              onPressed: onChange,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                textStyle: textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: const Text('Change'),
            ),
        ],
      ),
    );
  }
}

class _EventOptionCard extends StatelessWidget {
  final JournalEntryType type;
  final bool selected;
  final VoidCallback onTap;

  const _EventOptionCard({
    required this.type,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final style = JournalEventStyle.of(type);
    return Material(
      color: selected ? style.cardTint : AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.line,
              width: selected ? 1.8 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: style.circleBackground,
                  shape: BoxShape.circle,
                ),
                child: Icon(style.icon, size: 20, color: style.foreground),
              ),
              const SizedBox(height: 8),
              Text(
                type.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.ink,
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

class _ConditionChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ConditionChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.surface,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.lineStrong,
            ),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: selected ? AppColors.onPrimary : AppColors.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _WeatherSnapshotBanner extends StatelessWidget {
  final IconData icon;
  final String summary;
  final VoidCallback onTap;
  final bool hasWeather;

  const _WeatherSnapshotBanner({
    required this.icon,
    required this.summary,
    required this.onTap,
    required this.hasWeather,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: const Color(0xFFE7EFF5),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(icon, size: 22, color: AppColors.ink),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      summary,
                      style: textTheme.titleSmall?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hasWeather
                          ? 'Weather snapshot saved with this entry'
                          : 'Add optional weather details',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.tune_outlined, size: 18, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}
