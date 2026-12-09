import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/growing_space_input.dart';
import '../../domain/entities/location_option.dart';
import '../providers/garden_setup_provider.dart';
import '../widgets/garden_setup_scope.dart';
import '../widgets/growing_space_labels.dart';
import '../widgets/garden_setup_styles.dart';

class GrowingSpaceFormPage extends StatelessWidget {
  final int? spaceId;

  const GrowingSpaceFormPage({super.key, this.spaceId});

  @override
  Widget build(BuildContext context) {
    return GardenSetupScope(child: _GrowingSpaceFormBody(spaceId: spaceId));
  }
}

class _GrowingSpaceFormBody extends StatefulWidget {
  final int? spaceId;

  const _GrowingSpaceFormBody({this.spaceId});

  @override
  State<_GrowingSpaceFormBody> createState() => _GrowingSpaceFormBodyState();
}

class _GrowingSpaceFormBodyState extends State<_GrowingSpaceFormBody> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _otherTypeController = TextEditingController();
  final _locationController = TextEditingController();
  final _notesController = TextEditingController();

  Timer? _searchTimer;
  LocationOption? _location;

  String _environment = 'outdoor';
  String _spaceType = 'balcony';
  String _sunlight = '4-6';
  String _lightExposure = 'direct';
  String _medium = 'soil';
  String _rainAccess = 'exposed';
  String _support = 'no';
  String _care = 'daily';

  int _capacity = 1;
  bool _ready = false;

  bool get _isEdit => widget.spaceId != null;

  @override
  void initState() {
    super.initState();

    _ready = !_isEdit;

    if (_isEdit) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadExistingSpace();
      });
    }
  }

  Future<void> _loadExistingSpace() async {
    final provider = context.read<GardenSetupProvider>();

    final space = await provider.fetchSpaceDetail(widget.spaceId!);

    if (!mounted || space == null) return;

    setState(() {
      _nameController.text = space.name;
      _otherTypeController.text = space.otherSpaceType;
      _notesController.text = space.notes;

      _environment = space.environment;
      _spaceType = space.spaceType;
      _sunlight = space.sunlightRange;
      _lightExposure = space.lightExposure;
      _medium = space.growingMedium;
      _rainAccess = space.rainAccess;
      _support = space.supportAvailable;
      _care = space.careAvailability;
      _capacity = space.potCapacity;

      _location = LocationOption(
        id: space.geocodingId,
        name: space.city,
        region: space.region,
        country: space.country,
        latitude: space.latitude,
        longitude: space.longitude,
        timezone: space.timezone,
      );

      _locationController.text = _location!.displayName;
      _ready = true;
    });
  }

  void _onLocationChanged(String value) {
    _searchTimer?.cancel();

    final provider = context.read<GardenSetupProvider>();

    provider.clearLocationSearch();
    provider.clearError();

    setState(() {
      _location = null;
    });

    if (value.trim().length < 2) return;

    _searchTimer = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;

      provider.searchLocations(value);
    });
  }

  void _selectLocation(LocationOption location) {
    _searchTimer?.cancel();

    setState(() {
      _location = location;
      _locationController.text = location.displayName;
    });

    final provider = context.read<GardenSetupProvider>();
    provider.clearLocationSearch();
    provider.clearError();

    FocusScope.of(context).unfocus();
  }

  Future<void> _save() async {
    final provider = context.read<GardenSetupProvider>();

    if (provider.isSaving) return;
    if (!_formKey.currentState!.validate()) return;

    _searchTimer?.cancel();
    provider.clearLocationSearch();

    final input = GrowingSpaceInput(
      name: _nameController.text,
      environment: _environment,
      spaceType: _spaceType,
      otherSpaceType: _spaceType == 'other' ? _otherTypeController.text : '',
      location: _location!,
      sunlightRange: _sunlight,
      lightExposure: _lightExposure,
      growingMedium: _medium,
      rainAccess: _rainAccess,
      supportAvailable: _support,
      potCapacity: _capacity,
      careAvailability: _care,
      notes: _notesController.text,
    );

    final saved = _isEdit
        ? await provider.updateSpace(widget.spaceId!, input)
        : await provider.createSpace(input);

    if (!mounted || saved == null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isEdit
              ? 'Perubahan ruang berhasil disimpan.'
              : 'Ruang tanam berhasil ditambahkan.',
        ),
      ),
    );

    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.gardenSetup);
    }
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _nameController.dispose();
    _otherTypeController.dispose();
    _locationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GardenSetupProvider>();

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit ruang' : 'Ruang baru'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.gardenSetup);
            }
          },
        ),
      ),
      bottomNavigationBar: _ready
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton.icon(
                  onPressed: provider.isSaving ? null : _save,
                  style: GardenSetupStyles.pillButton,
                  icon: provider.isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check),
                  label: Text(
                    provider.isSaving ? 'Menyimpan...' : 'Simpan ruang',
                  ),
                ),
              ),
            )
          : null,
      body: !_ready
          ? provider.hasError
                ? ErrorView(
                    message: provider.errorMessage!,
                    onRetry: _loadExistingSpace,
                  )
                : const LoadingView()
          : AbsorbPointer(
              absorbing: provider.isSaving,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: Form(
                    key: _formKey,
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        if (provider.hasError)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Text(
                              provider.errorMessage!,
                              style: const TextStyle(color: AppColors.danger),
                            ),
                          ),

                        _section('Nama ruang'),

                        TextFormField(
                          controller: _nameController,
                          maxLength: 60,
                          decoration: const InputDecoration(
                            hintText: 'Mis. Balkon selatan',
                            helperText: 'Beri nama yang mudah kamu kenali.',
                            counterText: '',
                          ),
                          validator: (value) {
                            if ((value ?? '').trim().length < 2) {
                              return 'Nama minimal 2 karakter.';
                            }
                            return null;
                          },
                        ),

                        _choices(
                          'Lingkungan',
                          GrowingSpaceLabels.environments,
                          _environment,
                          (value) {
                            setState(() {
                              _environment = value;

                              if (value == 'indoor') {
                                _rainAccess = 'sheltered';
                              }
                            });
                          },
                        ),

                        _choices(
                          'Tipe ruang',
                          GrowingSpaceLabels.spaceTypes,
                          _spaceType,
                          (value) {
                            setState(() {
                              _spaceType = value;
                            });
                          },
                        ),

                        if (_spaceType == 'other')
                          TextFormField(
                            controller: _otherTypeController,
                            maxLength: 60,
                            decoration: const InputDecoration(
                              labelText: 'Tipe ruang lainnya',
                            ),
                            validator: (value) {
                              if ((value ?? '').trim().isEmpty) {
                                return 'Tipe ruang wajib diisi.';
                              }
                              return null;
                            },
                          ),

                        _section('Lokasi'),

                        TextFormField(
                          controller: _locationController,
                          onChanged: _onLocationChanged,
                          decoration: InputDecoration(
                            hintText: 'Cari nama kota',
                            suffixIcon: Icon(
                              _location == null
                                  ? Icons.search
                                  : Icons.check_circle,
                            ),
                          ),
                          validator: (_) {
                            if (_location == null) {
                              return 'Pilih lokasi dari hasil pencarian.';
                            }
                            return null;
                          },
                        ),

                        if (provider.isSearchingLocations)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: LinearProgressIndicator(),
                          ),

                        if (provider.locationResults.isNotEmpty)
                          Card(
                            child: Column(
                              children: [
                                for (final location in provider.locationResults)
                                  ListTile(
                                    leading: const Icon(
                                      Icons.location_on_outlined,
                                    ),
                                    title: Text(location.name),
                                    subtitle: Text(
                                      [
                                        location.region,
                                        location.country,
                                      ].where((v) => v.isNotEmpty).join(', '),
                                    ),
                                    onTap: () => _selectLocation(location),
                                  ),
                              ],
                            ),
                          ),

                        _choices(
                          'Sinar matahari per hari',
                          GrowingSpaceLabels.sunlightRanges,
                          _sunlight,
                          (value) {
                            setState(() => _sunlight = value);
                          },
                        ),

                        _choices(
                          'Paparan cahaya',
                          GrowingSpaceLabels.lightExposures,
                          _lightExposure,
                          (value) {
                            setState(() => _lightExposure = value);
                          },
                        ),

                        _choices(
                          'Media tanam',
                          GrowingSpaceLabels.growingMedia,
                          _medium,
                          (value) {
                            setState(() => _medium = value);
                          },
                        ),

                        _choices(
                          'Akses hujan',
                          _environment == 'indoor'
                              ? const {'sheltered': 'Terlindung'}
                              : GrowingSpaceLabels.rainAccesses,
                          _rainAccess,
                          (value) {
                            setState(() => _rainAccess = value);
                          },
                        ),

                        _choices(
                          'Ada penyangga?',
                          GrowingSpaceLabels.supportOptions,
                          _support,
                          (value) {
                            setState(() => _support = value);
                          },
                        ),

                        _section('Berapa pot muat?'),

                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Row(
                              children: [
                                const SizedBox(width: 8),
                                const Expanded(child: Text('Kapasitas pot')),
                                IconButton.filledTonal(
                                  onPressed: _capacity > 1
                                      ? () => setState(() => _capacity--)
                                      : null,
                                  icon: const Icon(Icons.remove),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  child: Text(
                                    '$_capacity',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge,
                                  ),
                                ),
                                IconButton.filled(
                                  onPressed: _capacity < 100
                                      ? () => setState(() => _capacity++)
                                      : null,
                                  icon: const Icon(Icons.add),
                                ),
                              ],
                            ),
                          ),
                        ),

                        _choices(
                          'Seberapa sering kamu merawat?',
                          GrowingSpaceLabels.careOptions,
                          _care,
                          (value) {
                            setState(() => _care = value);
                          },
                        ),

                        _section('Catatan (opsional)'),

                        TextFormField(
                          controller: _notesController,
                          maxLength: 500,
                          minLines: 3,
                          maxLines: 5,
                          decoration: const InputDecoration(
                            hintText: 'Catatan ruang tanam',
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _section(String label) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(
        label,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _choices(
    String title,
    Map<String, String> options,
    String value,
    ValueChanged<String> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _section(title),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final entry in options.entries)
              ChoiceChip(
                label: Text(entry.value),
                selected: entry.key == value,
                selectedColor: AppColors.primary,
                shape: GardenSetupStyles.pillShape,
                showCheckmark: false,
                backgroundColor: AppColors.surface,
                checkmarkColor: AppColors.onPrimary,
                labelStyle: TextStyle(
                  color: entry.key == value
                      ? AppColors.onPrimary
                      : AppColors.ink,
                ),
                onSelected: (_) {
                  onChanged(entry.key);
                },
              ),
          ],
        ),
      ],
    );
  }
}
