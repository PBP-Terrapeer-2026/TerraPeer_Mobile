import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../../../core/theme/app_colors.dart';

class GardenPlanDraft {
  final String name;
  final String location;
  final double latitude;
  final double longitude;
  final bool readyToPlant;

  const GardenPlanDraft({
    required this.name,
    required this.location,
    required this.latitude,
    required this.longitude,
    this.readyToPlant = false,
  });
}

Future<GardenPlanDraft?> showGardenPlanningForm(
  BuildContext context, {
  GardenPlanDraft? plan,
}) => showModalBottomSheet<GardenPlanDraft>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (_) => GardenPlanningForm(plan: plan),
);

class GardenPlanningForm extends StatefulWidget {
  final GardenPlanDraft? plan;
  const GardenPlanningForm({super.key, this.plan});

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

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final city = _selectedCity!;
    Navigator.pop(
      context,
      GardenPlanDraft(
        name: _name.text.trim(),
        location: city.label,
        latitude: city.latitude,
        longitude: city.longitude,
        readyToPlant: widget.plan?.readyToPlant ?? false,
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
  if (response.statusCode != 200)
    throw const FormatException('City search failed');
  final json = jsonDecode(response.body) as Map<String, dynamic>;
  return (json['results'] as List? ?? [])
      .whereType<Map<String, dynamic>>()
      .map(GardenCityResult.fromJson)
      .toList();
}
