import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/care_plant.dart';
import '../../domain/entities/care_task.dart';
import '../widgets/care_form_sections.dart';
import '../widgets/care_formatters.dart';

class CareTaskFormPage extends StatefulWidget {
  final List<CarePlant> plants;
  final CareTask? existingTask;
  final int? initialPlantId;
  final Future<void> Function(CareTaskDraft draft) onSubmit;

  const CareTaskFormPage({
    super.key,
    required this.plants,
    this.existingTask,
    this.initialPlantId,
    required this.onSubmit,
  });

  @override
  State<CareTaskFormPage> createState() => _CareTaskFormPageState();
}

class _CareTaskFormPageState extends State<CareTaskFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _repeatController;
  late final TextEditingController _instructionsController;

  late int _plantId;
  late String _actionType;
  late DateTime _dueDate;
  late CareRepeatMode _repeatMode;
  bool _isSubmitting = false;
  String? _formError;
  Map<String, List<String>> _fieldErrors = const {};

  bool get _isEditing => widget.existingTask != null;

  // Tugas baru hanya boleh untuk tanaman aktif; saat edit, tanaman asli tetap ditampilkan meski statusnya selesai.
  List<CarePlant> get _availablePlants {
    final active = widget.plants.where((p) => p.isActive).toList();
    final existing = widget.existingTask;
    if (existing != null && !active.any((p) => p.id == existing.plantId)) {
      final matched =
          widget.plants.where((p) => p.id == existing.plantId).toList();
      if (matched.isNotEmpty) return [...matched, ...active];
      return [
        CarePlant(
          id: existing.plantId,
          name: existing.plantName.isNotEmpty
              ? existing.plantName
              : 'Tanaman #${existing.plantId}',
          speciesName: existing.plantSpecies,
          status: existing.plantStatus,
        ),
        ...active,
      ];
    }
    return active;
  }

  @override
  void initState() {
    super.initState();
    final existing = widget.existingTask;
    final options = _availablePlants;

    if (existing != null) {
      _plantId = existing.plantId;
      _actionType = CareActionTypes.all.contains(existing.actionType)
          ? existing.actionType
          : CareActionTypes.watering;
      _dueDate = existing.dueDate;
      _repeatMode = switch (existing.repeatEvery) {
        null => CareRepeatMode.once,
        1 => CareRepeatMode.daily,
        7 => CareRepeatMode.weekly,
        _ => CareRepeatMode.custom,
      };
      _titleController = TextEditingController(text: existing.title);
      _repeatController = TextEditingController(
        text: existing.repeatEvery?.toString() ?? '3',
      );
      _instructionsController =
          TextEditingController(text: existing.instructions);
    } else {
      _plantId = (widget.initialPlantId != null &&
              options.any((p) => p.id == widget.initialPlantId))
          ? widget.initialPlantId!
          : options.first.id;
      _actionType = CareActionTypes.watering;
      final now = DateTime.now();
      _dueDate = DateTime(now.year, now.month, now.day);
      _repeatMode = CareRepeatMode.once;
      _titleController = TextEditingController(
        text: CareActionTypes.defaultTitleOf(_actionType),
      );
      _repeatController = TextEditingController(text: '3');
      _instructionsController = TextEditingController();
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _repeatController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  String? _serverErrorFor(String field) {
    final errors = _fieldErrors[field];
    return (errors == null || errors.isEmpty) ? null : errors.first;
  }

  // Memetakan 4 pill UI pengulangan (`Sekali`, `Harian`, `Mingguan`, `Tiap N hari`) ke integer `repeat_every` Django.
  int? get _resolvedRepeatEvery => switch (_repeatMode) {
        CareRepeatMode.once => null,
        CareRepeatMode.daily => 1,
        CareRepeatMode.weekly => 7,
        CareRepeatMode.custom => int.tryParse(_repeatController.text.trim()),
      };

  // Mengisi judul default otomatis saat ganti jenis tindakan, selama pengguna belum mengubah judulnya sendiri.
  void _selectActionType(String value) {
    if (_isSubmitting) return;
    final previousDefault = CareActionTypes.defaultTitleOf(_actionType);
    setState(() {
      _actionType = value;
      if (!_isEditing &&
          (_titleController.text.trim().isEmpty ||
              _titleController.text.trim() == previousDefault)) {
        _titleController.text = CareActionTypes.defaultTitleOf(value);
      }
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() {
        _dueDate = DateTime(picked.year, picked.month, picked.day);
      });
    }
  }

  // Validasi form di klien dulu, kirim draft ke API, lalu tampilkan error per-field DRF jika server menolak.
  Future<void> _submit() async {
    setState(() {
      _formError = null;
      _fieldErrors = const {};
    });
    if (!_formKey.currentState!.validate()) return;

    final draft = CareTaskDraft(
      plantId: _plantId,
      title: _titleController.text.trim(),
      actionType: _actionType,
      dueDate: _dueDate,
      repeatEvery: _resolvedRepeatEvery,
      instructions: _instructionsController.text.trim(),
    );

    setState(() => _isSubmitting = true);
    try {
      await widget.onSubmit(draft);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _formError = e.message;
        _fieldErrors = e.fieldErrors;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _formError = 'Gagal menyimpan tugas perawatan. Coba lagi.';
      });
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final plants = _availablePlants;
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final actionError = _serverErrorFor('action_type');

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit tugas' : 'Tugas baru'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'TUGAS PERAWATAN',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.9,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _isEditing ? 'Edit tugas perawatan' : 'Buat tugas baru',
                      style: textTheme.headlineMedium?.copyWith(
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tugas hanya bisa dibuat untuk tanaman aktif.',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (_formError != null) ...[
                      CareFormErrorBanner(message: _formError!),
                      const SizedBox(height: 14),
                    ],
                    const CareFieldLabel('Tanaman', requiredField: true),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<int>(
                      initialValue: _plantId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        errorText: _serverErrorFor('plant'),
                      ),
                      items: [
                        for (final plant in plants)
                          DropdownMenuItem<int>(
                            value: plant.id,
                            child: Text(
                              plant.speciesName.isNotEmpty
                                  ? '${plant.name} · ${plant.speciesName}'
                                  : plant.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: _isSubmitting
                          ? null
                          : (value) {
                              if (value != null) {
                                setState(() => _plantId = value);
                              }
                            },
                    ),
                    const SizedBox(height: 16),
                    const CareFieldLabel('Jenis tindakan', requiredField: true),
                    const SizedBox(height: 8),
                    CareActionTypeGrid(
                      selectedAction: _actionType,
                      onSelect: _selectActionType,
                    ),
                    if (actionError != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        actionError,
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    const CareFieldLabel('Judul', requiredField: true),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _titleController,
                      enabled: !_isSubmitting,
                      maxLength: 160,
                      decoration: InputDecoration(
                        hintText: 'Contoh: Siram pagi di pangkal batang',
                        errorText: _serverErrorFor('title'),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Judul tugas wajib diisi.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    const CareFieldLabel('Tanggal jadwal', requiredField: true),
                    const SizedBox(height: 6),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: _isSubmitting ? null : _pickDate,
                      child: InputDecorator(
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.calendar_today_outlined),
                          errorText: _serverErrorFor('due_date'),
                        ),
                        child: Text(formatCareDate(_dueDate)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const CareFieldLabel('Pengulangan'),
                    const SizedBox(height: 8),
                    CareRepeatModeSelector(
                      selected: _repeatMode,
                      onSelect: _isSubmitting
                          ? null
                          : (mode) => setState(() => _repeatMode = mode),
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: _repeatMode == CareRepeatMode.custom
                            ? Padding(
                                key: const ValueKey('custom-interval'),
                                padding: const EdgeInsets.only(top: 12),
                                child: TextFormField(
                                  controller: _repeatController,
                                  enabled: !_isSubmitting,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  decoration: InputDecoration(
                                    labelText: 'Interval pengulangan (hari)',
                                    hintText: 'Minimal 1 hari',
                                    errorText: _serverErrorFor('repeat_every'),
                                  ),
                                  validator: (value) {
                                    if (_repeatMode != CareRepeatMode.custom) {
                                      return null;
                                    }
                                    final parsed = int.tryParse(
                                      value?.trim() ?? '',
                                    );
                                    if (parsed == null || parsed < 1) {
                                      return 'Masukkan bilangan bulat minimal 1 hari.';
                                    }
                                    return null;
                                  },
                                ),
                              )
                            : const SizedBox.shrink(
                                key: ValueKey('no-custom-interval'),
                              ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const CareFieldLabel('Instruksi (opsional)'),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _instructionsController,
                      enabled: !_isSubmitting,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'Apa yang perlu dicek atau dilakukan?',
                        errorText: _serverErrorFor('instructions'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const CareFinishedPlantsNote(),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _isSubmitting
                                ? null
                                : () => Navigator.of(context).pop(false),
                            style: OutlinedButton.styleFrom(
                              shape: const StadiumBorder(),
                            ),
                            child: const Text('Batal'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: FilledButton.icon(
                            onPressed: _isSubmitting ? null : _submit,
                            style: FilledButton.styleFrom(
                              shape: const StadiumBorder(),
                            ),
                            icon: _isSubmitting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.check, size: 18),
                            label: Text(
                              _isEditing ? 'Simpan perubahan' : 'Simpan tugas',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
