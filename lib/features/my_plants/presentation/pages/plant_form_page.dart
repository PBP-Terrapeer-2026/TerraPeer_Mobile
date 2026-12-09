import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/plant.dart';
import '../../domain/entities/plant_photo.dart';
import '../../domain/entities/species_suggestion.dart';
import '../../domain/repositories/my_plants_repository.dart';
import '../formatting.dart';
import '../my_plants_routes.dart';
import '../providers/my_plants_provider.dart';
import '../widgets/photo_source_sheet.dart';

/// Add a plant (with an optional first photo) or edit one ([plantId] set).
class PlantFormPage extends StatefulWidget {
  final int? plantId;

  const PlantFormPage({super.key, this.plantId});

  bool get isEdit => plantId != null;

  @override
  State<PlantFormPage> createState() => _PlantFormPageState();
}

class _PlantFormPageState extends State<PlantFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _notes = TextEditingController();
  TextEditingController? _species; // owned by the Autocomplete field

  String _initialSpecies = '';
  DateTime _plantedOn = DateUtils.dateOnly(DateTime.now());
  int? _speciesId;
  PhotoUpload? _photo;

  bool _loading = false;
  String? _loadError;
  bool _saving = false;
  String? _error;
  Map<String, String> _serverErrors = const {};

  @override
  void initState() {
    super.initState();
    if (widget.isEdit) _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final plant = await context.read<MyPlantsRepository>().fetchPlant(
        widget.plantId!,
      );
      if (!mounted) return;
      _name.text = plant.name;
      _notes.text = plant.notes;
      _initialSpecies = plant.speciesName;
      _species?.text = plant.speciesName;
      _plantedOn = plant.plantedOn;
      _speciesId = plant.perenualSpeciesId;
    } on ApiException catch (e) {
      _loadError = e.message;
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _plantedOn.isAfter(today) ? today : _plantedOn,
      firstDate: DateTime(2000),
      lastDate: today, // the server refuses future planting dates too
      helpText: 'Tanggal tanam',
    );
    if (picked != null) setState(() => _plantedOn = picked);
  }

  Future<void> _pickPhoto() async {
    final photo = await pickPlantPhoto(context);
    if (photo != null && mounted) setState(() => _photo = photo);
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _error = null;
      _serverErrors = const {};
    });
    if (!_formKey.currentState!.validate()) return;

    final draft = PlantDraft(
      name: _name.text,
      speciesName: _species?.text ?? '',
      plantedOn: _plantedOn,
      notes: _notes.text,
      perenualSpeciesId: _speciesId,
    );
    final repository = context.read<MyPlantsRepository>();
    final list = context.read<MyPlantsProvider>();

    setState(() => _saving = true);
    try {
      final plant = widget.isEdit
          ? await repository.updatePlant(widget.plantId!, draft)
          : await repository.createPlant(draft, photo: _photo);
      list.upsert(plant);
      if (!mounted) return;
      if (widget.isEdit) {
        context.canPop()
            ? context.pop(plant)
            : context.go(AppRoutes.myPlantDetail(plant.id));
      } else {
        // Replace the form with the new plant's page, so back goes to the list.
        context.pushReplacement(AppRoutes.myPlantDetail(plant.id));
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      final fields = {
        for (final f in const [
          'name',
          'species_name',
          'planted_on',
          'notes',
          'photo',
        ])
          if (e.errorFor(f) != null) f: e.errorFor(f)!,
      };
      setState(() {
        _serverErrors = fields;
        // The date and photo have no error text of their own: show those on top.
        _error = fields.isEmpty
            ? e.message
            : (fields['planted_on'] ?? fields['photo']);
      });
      _formKey.currentState!.validate();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isEdit ? 'Edit tanaman' : 'Tambah tanaman';
    return Scaffold(
      appBar: AppBar(
        leading: MyPlantsBackButton(
          fallback: widget.isEdit
              ? AppRoutes.myPlantDetail(widget.plantId!)
              : AppRoutes.myPlants,
        ),
        title: Text(title),
      ),
      body: _loading
          ? const LoadingView()
          : _loadError != null
          ? ErrorView(message: _loadError!, onRetry: _load)
          : _form(context),
    );
  }

  Widget _form(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_error != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(_error!),
                    ),
                  TextFormField(
                    controller: _name,
                    enabled: !_saving,
                    maxLength: 120,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Nama tanaman',
                      hintText: 'mis. Tomat balkon',
                      prefixIcon: Icon(Icons.label_outline),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Nama wajib diisi.'
                        : _serverErrors['name'],
                  ),
                  const SizedBox(height: 8),
                  _SpeciesField(
                    initialValue: _initialSpecies,
                    enabled: !_saving,
                    onControllerReady: (c) => _species = c,
                    onSelected: (s) => _speciesId = s.id,
                    onTyped: () =>
                        _speciesId = null, // typed by hand: no catalogue link
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Spesies wajib diisi.'
                        : _serverErrors['species_name'],
                  ),
                  const SizedBox(height: 16),
                  InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Tanggal tanam',
                      prefixIcon: Icon(Icons.event_outlined),
                    ),
                    child: InkWell(
                      onTap: _saving ? null : _pickDate,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              formatDate(_plantedOn),
                              style: textTheme.bodyLarge,
                            ),
                          ),
                          const Icon(
                            Icons.edit_calendar_outlined,
                            size: 20,
                            color: AppColors.muted,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _notes,
                    enabled: !_saving,
                    maxLength: 2000,
                    minLines: 3,
                    maxLines: 6,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Catatan (opsional)',
                      alignLabelWithHint: true,
                    ),
                    validator: (_) => _serverErrors['notes'],
                  ),
                  if (!widget.isEdit) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Foto pertama (opsional)',
                      style: textTheme.titleSmall,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox.square(
                            dimension: 72,
                            child: _photo == null
                                ? const ColoredBox(
                                    color: AppColors.paper,
                                    child: Icon(
                                      Icons.image_outlined,
                                      color: AppColors.muted,
                                    ),
                                  )
                                : Image.memory(
                                    _photo!.bytes,
                                    fit: BoxFit.cover,
                                    errorBuilder:
                                        (context, error, stackTrace) =>
                                            const ColoredBox(
                                              color: AppColors.paper,
                                              child: Icon(
                                                Icons.broken_image_outlined,
                                                color: AppColors.muted,
                                              ),
                                            ),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _saving ? null : _pickPhoto,
                            icon: const Icon(Icons.add_a_photo_outlined),
                            label: Text(
                              _photo == null ? 'Tambah foto' : 'Ganti foto',
                            ),
                          ),
                        ),
                        if (_photo != null)
                          IconButton(
                            tooltip: 'Hapus foto',
                            onPressed: _saving
                                ? null
                                : () => setState(() => _photo = null),
                            icon: const Icon(Icons.close),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            widget.isEdit
                                ? 'Simpan perubahan'
                                : 'Tambah tanaman',
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Species text field with suggestions from the Perenual catalogue
/// (through the server, so the API key never ships in the app).
class _SpeciesField extends StatefulWidget {
  final String initialValue;
  final bool enabled;
  final ValueChanged<TextEditingController> onControllerReady;
  final ValueChanged<SpeciesSuggestion> onSelected;
  final VoidCallback onTyped;
  final FormFieldValidator<String> validator;

  const _SpeciesField({
    required this.initialValue,
    required this.enabled,
    required this.onControllerReady,
    required this.onSelected,
    required this.onTyped,
    required this.validator,
  });

  @override
  State<_SpeciesField> createState() => _SpeciesFieldState();
}

class _SpeciesFieldState extends State<_SpeciesField> {
  static const _debounce = Duration(milliseconds: 400);

  Timer? _timer;
  Completer<List<SpeciesSuggestion>>? _pending;
  String? _hint;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Debounced: only the last keystroke within [_debounce] hits the server.
  Future<Iterable<SpeciesSuggestion>> _options(TextEditingValue value) {
    final query = value.text.trim();
    _timer?.cancel();
    final previous = _pending;
    if (previous != null && !previous.isCompleted) {
      previous.complete(const []); // superseded
    }
    _pending = null;
    if (query.length < 2) return Future.value(const []);

    final completer = Completer<List<SpeciesSuggestion>>();
    _pending = completer;
    final repository = context.read<MyPlantsRepository>();
    _timer = Timer(_debounce, () async {
      try {
        final results = await repository.searchSpecies(query);
        final current = identical(
          _pending,
          completer,
        ); // not superseded by newer typing
        if (mounted && current && _hint != null) setState(() => _hint = null);
        if (!completer.isCompleted) completer.complete(results);
      } on ApiException catch (e) {
        if (mounted && identical(_pending, completer)) {
          setState(() => _hint = e.message);
        }
        if (!completer.isCompleted) completer.complete(const []);
      }
    });
    return completer.future;
  }

  @override
  Widget build(BuildContext context) {
    return Autocomplete<SpeciesSuggestion>(
      initialValue: TextEditingValue(text: widget.initialValue),
      optionsBuilder: _options,
      displayStringForOption: (s) => s.name,
      onSelected: widget.onSelected,
      optionsViewBuilder: (context, onSelected, options) => Align(
        alignment: Alignment.topLeft,
        child: Material(
          elevation: 4,
          borderRadius: BorderRadius.circular(12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 260, maxWidth: 520),
            child: ListView(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              children: [
                for (final option in options)
                  ListTile(
                    title: Text(option.name),
                    subtitle: option.scientificName.isEmpty
                        ? null
                        : Text(
                            option.scientificName,
                            style: const TextStyle(fontStyle: FontStyle.italic),
                          ),
                    onTap: () => onSelected(option),
                  ),
              ],
            ),
          ),
        ),
      ),
      fieldViewBuilder: (context, controller, focusNode, onSubmitted) {
        widget.onControllerReady(controller);
        return TextFormField(
          controller: controller,
          focusNode: focusNode,
          enabled: widget.enabled,
          maxLength: 160,
          onChanged: (_) => widget.onTyped(),
          decoration: InputDecoration(
            labelText: 'Spesies',
            hintText: 'Ketik minimal 2 huruf untuk saran',
            helperText: _hint,
            prefixIcon: const Icon(Icons.local_florist_outlined),
          ),
          validator: widget.validator,
        );
      },
    );
  }
}
