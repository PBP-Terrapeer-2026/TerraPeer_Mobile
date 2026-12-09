import 'package:flutter/material.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/journal_entry.dart';
import '../../domain/entities/journal_plant.dart';
import '../providers/garden_journal_provider.dart';
import '../widgets/journal_plant_avatar.dart';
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
  static const _customUnitValue = '__custom__';
  static const List<String> _presetHarvestUnits = [
    'grams',
    'kilograms',
    'pieces',
    'bunches',
    'leaves',
    'cups',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _notesController;
  late final TextEditingController _harvestQtyController;
  late final TextEditingController _harvestUnitController;

  JournalPlant? _selectedPlant;
  late DateTime _selectedDate;
  late JournalEntryType _selectedType;
  String? _selectedUnitOption;
  JournalPlantCondition? _selectedCondition;
  JournalWeatherCondition? _weatherCondition;
  String _weatherSummary = '';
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

      final existingUnit = existing.harvestUnit.trim();
      final matchedPreset = _presetHarvestUnits.cast<String?>().firstWhere(
        (u) => u?.toLowerCase() == existingUnit.toLowerCase(),
        orElse: () => null,
      );
      if (matchedPreset != null) {
        _selectedUnitOption = matchedPreset;
        _harvestUnitController = TextEditingController(text: matchedPreset);
      } else if (existingUnit.isNotEmpty) {
        _selectedUnitOption = _customUnitValue;
        _harvestUnitController = TextEditingController(text: existingUnit);
      } else {
        _selectedUnitOption = null;
        _harvestUnitController = TextEditingController();
      }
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

  List<JournalPlant> get _availablePlants {
    final base = List<JournalPlant>.of(widget.provider.plants);
    final selected = _selectedPlant;
    if (selected != null && !base.any((p) => p.id == selected.id)) {
      base.insert(0, selected);
    }
    return base;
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
      if (applySnapshot && snapshot.summaryText.isNotEmpty) {
        _weatherCondition = snapshot.condition;
        _weatherSummary = snapshot.summaryText;
      }
    });
  }

  void _selectPlant(JournalPlant plant) {
    if (_selectedPlant?.id == plant.id) return;
    setState(() {
      _weatherRequestId++;
      _selectedPlant = plant;
      if (!widget.isEditing) {
        _weatherCondition = null;
        _weatherSummary = '';
      }
    });
    _loadWeatherForPlant(
      plant.id,
      applySnapshot: !widget.isEditing || _weatherSummary.trim().isEmpty,
    );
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
                        hintText: 'e.g., Sunny, 31°C',
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => Navigator.pop(sheetContext, true),
                        style: FilledButton.styleFrom(
                          shape: const StadiumBorder(),
                        ),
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
    var resolvedHarvestUnit = '';
    if (_selectedType == JournalEntryType.harvest) {
      harvestQty = double.tryParse(_harvestQtyController.text.trim());
      if (_selectedUnitOption == _customUnitValue) {
        resolvedHarvestUnit = _harvestUnitController.text.trim();
      } else {
        resolvedHarvestUnit = _selectedUnitOption ?? '';
      }
    }

    final draft = JournalEntryDraft(
      plantId: _selectedPlant!.id,
      entryDate: _selectedDate,
      entryType: _selectedType,
      title: _titleController.text.trim(),
      notes: _notesController.text.trim(),
      condition: _selectedCondition,
      harvestQuantity: harvestQty,
      harvestUnit: resolvedHarvestUnit,
      weatherCondition: _weatherCondition,
      weatherSummary: _weatherSummary.trim(),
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
    final plants = _availablePlants;
    final hasWeather =
        _weatherSummary.trim().isNotEmpty || _weatherCondition != null;
    final weatherDisplay = _weatherSummary.trim().isNotEmpty
        ? _weatherSummary.trim()
        : (_weatherCondition?.label ?? 'Add weather details');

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
          widget.isEditing ? 'Edit entry' : 'New entry',
          style: textTheme.headlineSmall?.copyWith(
            color: AppColors.ink,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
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

                // Plant selector (horizontal illustrated cards like Figma).
                const _SectionLabel('Plant'),
                const SizedBox(height: 10),
                if (plants.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Text(
                      'No plants in My Plants yet. Add a plant first.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                  )
                else
                  SizedBox(
                    height: 112,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: plants.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (context, index) {
                        final plant = plants[index];
                        final selected = plant.id == _selectedPlant?.id;
                        return _PlantOptionCard(
                          plant: plant,
                          index: index,
                          selected: selected,
                          onTap: () => _selectPlant(plant),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 8),
                Text(
                  'Fetched from My Plants. Name is saved as history.',
                  style: textTheme.bodySmall?.copyWith(color: AppColors.muted),
                ),
                const SizedBox(height: 18),

                // Date picker.
                const _SectionLabel('Date'),
                const SizedBox(height: 8),
                Material(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.lineStrong),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              JournalDateFormatter.fullPickerDate(
                                _selectedDate,
                              ),
                              style: textTheme.bodyLarge?.copyWith(
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 20,
                            color: AppColors.muted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // Entry type pills.
                const _SectionLabel('Entry type'),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final type in JournalEntryType.values)
                      _EntryTypePill(
                        type: type,
                        selected: _selectedType == type,
                        onTap: () => setState(() => _selectedType = type),
                      ),
                  ],
                ),
                const SizedBox(height: 18),

                // Title.
                const _SectionLabel('Title'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _titleController,
                  textInputAction: TextInputAction.next,
                  decoration: _inputDecoration('e.g., Fruits turning orange'),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter a title.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),

                // Notes + live character count.
                const _SectionLabel('Notes'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _notesController,
                  minLines: 3,
                  maxLines: 6,
                  maxLength: 2000,
                  buildCounter: (
                    _, {
                    required currentLength,
                    required isFocused,
                    maxLength,
                  }) => null,
                  decoration: _inputDecoration(
                    'e.g., Two tomatoes turning orange. Leaves look healthy.',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your notes.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 6),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _notesController,
                  builder: (context, value, _) {
                    return Text(
                      '${value.text.length}/2000',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.muted,
                      ),
                    );
                  },
                ),

                // Conditional Harvest yield card.
                if (_selectedType == JournalEntryType.harvest) ...[
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF6ECDD),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFEADBC3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.grass_outlined,
                              size: 18,
                              color: Color(0xFF8B6220),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Harvest yield',
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF8B6220),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 10,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Quantity',
                                    style: textTheme.labelMedium?.copyWith(
                                      color: AppColors.ink,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  TextFormField(
                                    controller: _harvestQtyController,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    decoration: _inputDecoration('e.g., 120'),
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
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 12,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Unit',
                                    style: textTheme.labelMedium?.copyWith(
                                      color: AppColors.ink,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  DropdownButtonFormField<String>(
                                    key: ValueKey(_selectedUnitOption),
                                    initialValue: _selectedUnitOption,
                                    isExpanded: true,
                                    dropdownColor: AppColors.surface,
                                    icon: const Icon(
                                      Icons.keyboard_arrow_down,
                                      color: AppColors.muted,
                                    ),
                                    hint: Text(
                                      'Select unit',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: AppColors.muted.withValues(
                                          alpha: 0.72,
                                        ),
                                      ),
                                    ),
                                    decoration:
                                        _inputDecoration(null).copyWith(
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 14,
                                              ),
                                        ),
                                    items: [
                                      for (final unit in _presetHarvestUnits)
                                        DropdownMenuItem<String>(
                                          value: unit,
                                          child: Text(
                                            unit,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      const DropdownMenuItem<String>(
                                        value: _customUnitValue,
                                        child: Text(
                                          'Other (custom)',
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                    onChanged: (value) {
                                      setState(() {
                                        _selectedUnitOption = value;
                                        if (value != null &&
                                            value != _customUnitValue) {
                                          _harvestUnitController.text = value;
                                        } else if (value == _customUnitValue &&
                                            _presetHarvestUnits.contains(
                                              _harvestUnitController.text
                                                  .trim(),
                                            )) {
                                          _harvestUnitController.clear();
                                        }
                                      });
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (_selectedUnitOption == _customUnitValue) ...[
                          const SizedBox(height: 12),
                          Text(
                            'Custom unit',
                            style: textTheme.labelMedium?.copyWith(
                              color: AppColors.ink,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _harvestUnitController,
                            maxLength: 30,
                            buildCounter: (
                              _, {
                              required currentLength,
                              required isFocused,
                              maxLength,
                            }) => null,
                            decoration: _inputDecoration(
                              'e.g., baskets, pods, oz',
                            ),
                            validator: (value) {
                              if (_selectedType != JournalEntryType.harvest ||
                                  _selectedUnitOption != _customUnitValue) {
                                return null;
                              }
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter a custom unit.';
                              }
                              return null;
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),

                // Weather (optional).
                const _SectionLabel('Weather (optional)'),
                const SizedBox(height: 8),
                Material(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    onTap: _editWeatherSnapshot,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.lineStrong),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              weatherDisplay,
                              style: textTheme.bodyLarge?.copyWith(
                                color: hasWeather
                                    ? AppColors.ink
                                    : AppColors.muted,
                              ),
                            ),
                          ),
                          Icon(
                            journalWeatherIcon(_weatherCondition),
                            size: 20,
                            color: AppColors.muted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // Plant condition (optional).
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
                          _selectedCondition =
                              _selectedCondition == cond ? null : cond;
                        }),
                      ),
                  ],
                ),
              ],
            ),
          ),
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
              minimumSize: const Size.fromHeight(52),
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
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.check, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        widget.isEditing ? 'Save changes' : 'Save entry',
                        style: textTheme.titleMedium?.copyWith(
                          color: AppColors.onPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String? hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: AppColors.muted.withValues(alpha: 0.72)),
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

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
        color: AppColors.ink,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _PlantOptionCard extends StatelessWidget {
  final JournalPlant plant;
  final int index;
  final bool selected;
  final VoidCallback onTap;

  const _PlantOptionCard({
    required this.plant,
    required this.index,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFE2ECE1) : AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: 112,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.line,
              width: selected ? 1.8 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              JournalPlantAvatar(
                plantName: plant.name,
                speciesName: plant.speciesName,
                index: index,
                size: 54,
              ),
              const SizedBox(height: 8),
              Text(
                plant.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.ink,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EntryTypePill extends StatelessWidget {
  final JournalEntryType type;
  final bool selected;
  final VoidCallback onTap;

  const _EntryTypePill({
    required this.type,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final style = JournalEventStyle.of(type);
    final bg = selected ? style.selectedBackground : style.pillBackground;
    final fg = selected ? Colors.white : style.foreground;

    return Material(
      color: bg,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(selected ? Icons.check : style.icon, size: 16, color: fg),
              const SizedBox(width: 6),
              Text(
                type.label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: fg,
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
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.lineStrong,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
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
