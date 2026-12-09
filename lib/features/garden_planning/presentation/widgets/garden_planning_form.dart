import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;

import '../../../../core/theme/app_colors.dart';
import '../../data/models/garden_planning_models.dart';

class GardenPlanDraft {
  final int? id;
  final String name;
  final String location;
  final double latitude;
  final double longitude;
  final bool readyToPlant;
  final String status;
  final bool isDraft;
  final Map<String, dynamic> environmentProfile;

  const GardenPlanDraft({
    this.id,
    required this.name,
    required this.location,
    required this.latitude,
    required this.longitude,
    this.readyToPlant = false,
    this.status = 'planning',
    this.isDraft = true,
    this.environmentProfile = const {},
  });

  factory GardenPlanDraft.fromModel(GardenPlanModel model) => GardenPlanDraft(
    id: model.id,
    name: model.name,
    location: model.locationName,
    latitude: model.latitude,
    longitude: model.longitude,
    readyToPlant: model.status == 'ready',
    status: model.status,
    isDraft: model.isDraft,
    environmentProfile: model.environmentProfile,
  );

  GardenPlanWriteModel toWriteModel() => GardenPlanWriteModel(
    name: name,
    locationName: location,
    latitude: latitude,
    longitude: longitude,
    environmentProfile: environmentProfile,
    isDraft: isDraft,
    status: status,
  );
}

Future<GardenPlanDraft?> showGardenPlanningForm(
  BuildContext context, {
  GardenPlanDraft? plan,
  Future<void> Function()? onDelete,
}) => showModalBottomSheet<GardenPlanDraft>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (_) => GardenPlanningForm(plan: plan, onDelete: onDelete),
);

class GardenPlanningForm extends StatefulWidget {
  final GardenPlanDraft? plan;
  final Future<void> Function()? onDelete;
  const GardenPlanningForm({super.key, this.plan, this.onDelete});

  @override
  State<GardenPlanningForm> createState() => _GardenPlanningFormState();
}

class _GardenPlanningFormState extends State<GardenPlanningForm> {
  late final TextEditingController _name = TextEditingController(
    text: widget.plan?.name ?? '',
  );
  late final TextEditingController _city = TextEditingController(
    text: widget.plan?.location ?? '',
  );
  late final TextEditingController _rain = TextEditingController(
    text: widget.plan?.environmentProfile['avg_rain_mm']?.toString() ?? '',
  );
  late final TextEditingController _temperature = TextEditingController(
    text: widget.plan?.environmentProfile['avg_temp_c']?.toString() ?? '',
  );
  late final TextEditingController _radiation = TextEditingController(
    text: widget.plan?.environmentProfile['avg_radiation']?.toString() ?? '',
  );
  late final TextEditingController _humidity = TextEditingController(
    text: widget.plan?.environmentProfile['avg_humidity']?.toString() ?? '',
  );
  late String _status = widget.plan?.status ?? 'planning';
  late bool _isDraft = widget.plan?.isDraft ?? true;
  final _formKey = GlobalKey<FormState>();
  Timer? _debounce;
  List<GardenCityResult> _results = [];
  GardenCityResult? _selectedCity;
  bool _searching = false;
  String? _searchError;

  @override
  void initState() {
    super.initState();
    final existing = widget.plan;
    if (existing != null) {
      _selectedCity = GardenCityResult(
        label: existing.location,
        latitude: existing.latitude,
        longitude: existing.longitude,
      );
    }
    _city.addListener(_onCityChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _city.removeListener(_onCityChanged);
    _name.dispose();
    _city.dispose();
    _rain.dispose();
    _temperature.dispose();
    _radiation.dispose();
    _humidity.dispose();
    super.dispose();
  }

  void _onCityChanged() {
    final query = _city.text.trim();
    if (_selectedCity != null && _selectedCity!.label != query) {
      setState(() => _selectedCity = null);
    }
    _debounce?.cancel();
    if (query.length < 2) {
      setState(() {
        _results = [];
        _searchError = null;
        _searching = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _search(query);
    });
  }

  Future<void> _search(String query) async {
    setState(() {
      _searching = true;
      _searchError = null;
    });
    try {
      final results = await searchGardenCities(query);
      if (!mounted || query != _city.text.trim()) return;
      setState(() {
        _results = results;
        _searching = false;
      });
    } catch (_) {
      if (!mounted || query != _city.text.trim()) return;
      setState(() {
        _results = [];
        _searching = false;
        _searchError = 'Could not search cities. Check your connection.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: Container(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
      decoration: const BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SafeArea(
        top: false,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.lineStrong,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  widget.plan == null ? 'New garden plan' : 'Edit garden plan',
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  'Give your growing space a name and a home.',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: AppColors.muted),
                ),
                const SizedBox(height: 20),
                _textField(
                  label: 'Plan name',
                  controller: _name,
                  hint: 'e.g. Balcony herbs',
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a plan name'
                      : null,
                ),
                const SizedBox(height: 14),
                _cityField(),
                if (_searchError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _searchError!,
                    style: const TextStyle(color: AppColors.danger),
                  ),
                ],
                if (_selectedCity != null) ...[
                  const SizedBox(height: 10),
                  _CoordinateResult(city: _selectedCity!),
                ],
                const SizedBox(height: 18),
                _statusField(),
                const SizedBox(height: 12),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: _isDraft,
                  onChanged: (value) => setState(() => _isDraft = value),
                  title: const Text('Save as draft'),
                  subtitle: const Text('Keep this plan in progress.'),
                ),
                const SizedBox(height: 12),
                _environmentFields(),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _save,
                    child: Text(
                      widget.plan == null ? 'Save garden plan' : 'Save changes',
                    ),
                  ),
                ),
                if (widget.plan != null && widget.onDelete != null) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: widget.onDelete,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.danger,
                        side: const BorderSide(color: AppColors.danger),
                      ),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Delete plan'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _cityField() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'City',
        style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.ink),
      ),
      const SizedBox(height: 7),
      TextFormField(
        controller: _city,
        validator: (_) =>
            _selectedCity == null ? 'Choose a city from the results' : null,
        decoration: InputDecoration(
          hintText: 'Search for a city',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searching
              ? const Padding(
                  padding: EdgeInsets.all(14),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : null,
        ),
      ),
      if (_results.isNotEmpty) ...[
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            children: [
              for (final city in _results)
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.location_city_outlined),
                  title: Text(city.label),
                  subtitle: Text(
                    '${city.latitude.toStringAsFixed(3)}, ${city.longitude.toStringAsFixed(3)}',
                  ),
                  onTap: () {
                    _debounce?.cancel();
                    _city.removeListener(_onCityChanged);
                    _city.text = city.label;
                    _city.addListener(_onCityChanged);
                    setState(() {
                      _selectedCity = city;
                      _results = [];
                      _searching = false;
                      _searchError = null;
                    });
                  },
                ),
            ],
          ),
        ),
      ],
    ],
  );

  Widget _textField({
    required String label,
    required TextEditingController controller,
    String? hint,
    String? Function(String?)? validator,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
      ),
      const SizedBox(height: 7),
      TextFormField(
        controller: controller,
        validator: validator,
        decoration: InputDecoration(hintText: hint),
      ),
    ],
  );

  Widget _statusField() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Plan status', style: TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 7),
      DropdownButtonFormField<String>(
        initialValue: _status,
        decoration: const InputDecoration(),
        items: const [
          DropdownMenuItem(value: 'planning', child: Text('Planning')),
          DropdownMenuItem(value: 'ready', child: Text('Ready to plant')),
          DropdownMenuItem(value: 'planted', child: Text('Planted')),
        ],
        onChanged: (value) => setState(() => _status = value ?? 'planning'),
      ),
    ],
  );

  Widget _environmentFields() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Environment profile',
        style: Theme.of(context).textTheme.titleSmall,
      ),
      const SizedBox(height: 5),
      Text(
        'Optional weather values for this growing space.',
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: AppColors.muted),
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(child: _numberField('Average rain (mm)', _rain)),
          const SizedBox(width: 10),
          Expanded(child: _numberField('Temperature (°C)', _temperature)),
        ],
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(child: _numberField('Radiation', _radiation)),
          const SizedBox(width: 10),
          Expanded(child: _numberField('Humidity (%)', _humidity)),
        ],
      ),
    ],
  );

  Widget _numberField(String label, TextEditingController controller) =>
      TextFormField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label, hintText: 'Optional'),
        validator: (value) {
          if (value == null || value.trim().isEmpty) return null;
          return double.tryParse(value.trim()) == null
              ? 'Enter a number'
              : null;
        },
      );

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final city = _selectedCity!;
    final profile = <String, dynamic>{};
    for (final entry in {
      'avg_rain_mm': _rain,
      'avg_temp_c': _temperature,
      'avg_radiation': _radiation,
      'avg_humidity': _humidity,
    }.entries) {
      final value = double.tryParse(entry.value.text.trim());
      if (value != null) profile[entry.key] = value;
    }
    Navigator.pop(
      context,
      GardenPlanDraft(
        id: widget.plan?.id,
        name: _name.text.trim(),
        location: city.label,
        latitude: city.latitude,
        longitude: city.longitude,
        readyToPlant: _status == 'ready',
        status: _status,
        isDraft: _isDraft,
        environmentProfile: profile,
      ),
    );
  }
}

class _CoordinateResult extends StatelessWidget {
  final GardenCityResult city;
  const _CoordinateResult({required this.city});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: const Color(0xFFE9EEE3),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        Expanded(child: _value('Latitude', city.latitude)),
        const SizedBox(width: 12),
        Expanded(child: _value('Longitude', city.longitude)),
      ],
    ),
  );

  Widget _value(String label, double value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
      const SizedBox(height: 3),
      Text(
        value.toStringAsFixed(4),
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
      ),
    ],
  );
}

class GardenCityResult {
  final String label;
  final double latitude;
  final double longitude;

  const GardenCityResult({
    required this.label,
    required this.latitude,
    required this.longitude,
  });

  factory GardenCityResult.fromJson(Map<String, dynamic> json) {
    final name = json['name'] as String? ?? '';
    final parts = <String>[
      name,
      if ((json['admin1'] as String?)?.isNotEmpty ?? false)
        json['admin1'] as String,
      if ((json['country'] as String?)?.isNotEmpty ?? false)
        json['country'] as String,
    ];
    return GardenCityResult(
      label: parts.toSet().join(', '),
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
    );
  }
}

Future<List<GardenCityResult>> searchGardenCities(String query) async {
  final uri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
    'name': query,
    'count': '5',
    'language': 'id',
    'format': 'json',
  });
  final response = await http.get(uri).timeout(const Duration(seconds: 8));
  if (response.statusCode != 200) {
    throw const FormatException('City search failed');
  }
  final json = jsonDecode(response.body) as Map<String, dynamic>;
  return (json['results'] as List? ?? [])
      .whereType<Map<String, dynamic>>()
      .map(GardenCityResult.fromJson)
      .toList();
}

// Pot form
Future<PotWriteModel?> showGardenPotForm(BuildContext context) =>
    showModalBottomSheet<PotWriteModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const GardenPotForm(),
    );

class GardenPotForm extends StatefulWidget {
  const GardenPotForm({super.key});

  @override
  State<GardenPotForm> createState() => _GardenPotFormState();
}

class _GardenPotFormState extends State<GardenPotForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _sizeController = TextEditingController();
  String _material = 'plastik';
  bool _drainage = true;

  static const _materials = <String, String>{
    'plastik': 'Plastik',
    'terakota': 'Terakota',
    'keramik glazed': 'Keramik glazed',
    'kayu/plastik': 'Kayu/plastik',
  };

  @override
  void dispose() {
    _nameController.dispose();
    _sizeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: Container(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
      decoration: const BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SafeArea(
        top: false,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.lineStrong,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Add a pot',
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  'Keep your container details with your garden plan.',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: AppColors.muted),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Pot name',
                    hintText: 'e.g. Balcony tomato pot',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a pot name'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _sizeController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Size (cm)',
                    hintText: 'e.g. 25',
                  ),
                  validator: (value) {
                    final size = int.tryParse(value?.trim() ?? '');
                    return size == null || size < 1
                        ? 'Enter a size of at least 1 cm'
                        : null;
                  },
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _material,
                  decoration: const InputDecoration(labelText: 'Material'),
                  items: [
                    for (final entry in _materials.entries)
                      DropdownMenuItem(
                        value: entry.key,
                        child: Text(entry.value),
                      ),
                  ],
                  onChanged: (value) =>
                      setState(() => _material = value ?? 'plastik'),
                ),
                const SizedBox(height: 8),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: _drainage,
                  onChanged: (value) => setState(() => _drainage = value),
                  title: const Text('Has drainage holes'),
                  subtitle: const Text('Recommended for healthy roots.'),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _save,
                    icon: const Icon(Icons.add),
                    label: const Text('Add pot'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      PotWriteModel(
        name: _nameController.text.trim(),
        sizeCm: int.parse(_sizeController.text.trim()),
        material: _material,
        drainage: _drainage,
      ),
    );
  }
}
