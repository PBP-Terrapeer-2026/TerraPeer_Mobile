import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/network/api_exception.dart';
import '../../domain/entities/care_plant.dart';
import '../../domain/entities/care_task.dart';
import '../widgets/care_task_card.dart';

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
  late bool _isRepeating;
  bool _isSubmitting = false;
  String? _formError;
  Map<String, List<String>> _fieldErrors = const {};

  bool get _isEditing => widget.existingTask != null;

  List<CarePlant> get _availablePlants {
    final active = widget.plants.where((p) => p.isActive).toList();
    final existing = widget.existingTask;
    if (existing != null && !active.any((p) => p.id == existing.plantId)) {
      final matched = widget.plants
          .where((p) => p.id == existing.plantId)
          .toList();
      if (matched.isNotEmpty) {
        return [...matched, ...active];
      }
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
      _isRepeating = existing.repeatEvery != null;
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
      _isRepeating = false;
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

  Future<void> _submit() async {
    setState(() {
      _formError = null;
      _fieldErrors = const {};
    });
    if (!_formKey.currentState!.validate()) return;

    final int? repeatEvery =
        _isRepeating ? int.tryParse(_repeatController.text.trim()) : null;

    final draft = CareTaskDraft(
      plantId: _plantId,
      title: _titleController.text.trim(),
      actionType: _actionType,
      dueDate: _dueDate,
      repeatEvery: repeatEvery,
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
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Edit Tugas Perawatan' : 'Tambah Tugas Perawatan',
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_formError != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colors.error.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: colors.error.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.error_outline, color: colors.error),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _formError!,
                                style: TextStyle(color: colors.error),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    DropdownButtonFormField<int>(
                      initialValue: _plantId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'Tanaman',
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
                    DropdownButtonFormField<String>(
                      initialValue: _actionType,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'Jenis Tindakan',
                        errorText: _serverErrorFor('action_type'),
                      ),
                      items: [
                        for (final action in CareActionTypes.all)
                          DropdownMenuItem<String>(
                            value: action,
                            child: Text(CareActionTypes.labelOf(action)),
                          ),
                      ],
                      onChanged: _isSubmitting
                          ? null
                          : (value) {
                              if (value == null) return;
                              final previousDefault =
                                  CareActionTypes.defaultTitleOf(_actionType);
                              setState(() {
                                _actionType = value;
                                if (!_isEditing &&
                                    (_titleController.text.trim().isEmpty ||
                                        _titleController.text.trim() ==
                                            previousDefault)) {
                                  _titleController.text =
                                      CareActionTypes.defaultTitleOf(value);
                                }
                              });
                            },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _titleController,
                      enabled: !_isSubmitting,
                      maxLength: 160,
                      decoration: InputDecoration(
                        labelText: 'Judul Tugas',
                        hintText: 'Contoh: Siram pagi',
                        errorText: _serverErrorFor('title'),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Judul tugas wajib diisi.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: _isSubmitting ? null : _pickDate,
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'Tanggal Jatuh Tempo',
                          suffixIcon: const Icon(Icons.calendar_today_outlined),
                          errorText: _serverErrorFor('due_date'),
                        ),
                        child: Text(formatCareDate(_dueDate)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Ulangi secara berkala'),
                      subtitle: const Text(
                        'Otomatis buat jadwal berikutnya saat tugas selesai',
                      ),
                      value: _isRepeating,
                      onChanged: _isSubmitting
                          ? null
                          : (val) => setState(() => _isRepeating = val),
                    ),
                    if (_isRepeating) ...[
                      const SizedBox(height: 8),
                      TextFormField(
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
                          if (!_isRepeating) return null;
                          final parsed = int.tryParse(value?.trim() ?? '');
                          if (parsed == null || parsed < 1) {
                            return 'Masukkan bilangan bulat minimal 1 hari.';
                          }
                          return null;
                        },
                      ),
                    ],
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _instructionsController,
                      enabled: !_isSubmitting,
                      maxLines: 4,
                      decoration: InputDecoration(
                        labelText: 'Instruksi (opsional)',
                        hintText: 'Apa yang perlu dicek atau dilakukan?',
                        alignLabelWithHint: true,
                        errorText: _serverErrorFor('instructions'),
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _isSubmitting ? null : _submit,
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(_isEditing ? 'Simpan Perubahan' : 'Simpan Tugas'),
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
