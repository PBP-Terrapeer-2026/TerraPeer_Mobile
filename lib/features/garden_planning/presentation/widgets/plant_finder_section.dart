import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../../../core/theme/app_colors.dart';
import 'garden_planning_form.dart';

/// Presentation-first plant finder. Weather is fetched from Open-Meteo;
/// recommendation cards are local UI fixtures until the mobile API is wired.
class PlantFinderSection extends StatefulWidget {
  const PlantFinderSection({super.key});

  @override
  State<PlantFinderSection> createState() => _PlantFinderSectionState();
}

class _PlantFinderSectionState extends State<PlantFinderSection> {
  final _cityController = TextEditingController();
  Timer? _debounce;
  List<GardenCityResult> _cities = [];
  GardenCityResult? _selectedCity;
  bool _searchingCities = false;
  bool _fetching = false;
  String? _error;
  Map<String, double>? _weather;
  List<_PlantSuggestion> _plants = [];

  static const _samplePlants = [
    _PlantSuggestion(
      name: 'Sweet basil',
      description: 'A fragrant kitchen herb that enjoys warm, bright spaces.',
      watering: 'Average',
      sunlight: 'Part sun',
      icon: Icons.spa_outlined,
    ),
    _PlantSuggestion(
      name: 'Cherry tomato',
      description: 'A compact fruiting plant for a sunny balcony or patio.',
      watering: 'Average',
      sunlight: 'Full sun',
      icon: Icons.local_florist_outlined,
    ),
    _PlantSuggestion(
      name: 'Bird’s-eye chili',
      description: 'A productive container plant suited to warm weather.',
      watering: 'Average',
      sunlight: 'Part sun',
      icon: Icons.eco_outlined,
    ),
  ];

  @override
  void dispose() {
    _debounce?.cancel();
    _cityController.dispose();
    super.dispose();
  }

  void _onCityChanged(String value) {
    final query = value.trim();
    _debounce?.cancel();
    setState(() {
      _selectedCity = null;
      _cities = [];
      _weather = null;
      _plants = [];
      _error = null;
      _searchingCities = query.length >= 2;
    });
    if (query.length < 2) return;
    _debounce = Timer(
      const Duration(milliseconds: 350),
      () => _searchCity(query),
    );
  }

  Future<void> _searchCity(String query) async {
    try {
      final results = await searchGardenCities(query);
      if (!mounted || query != _cityController.text.trim()) return;
      setState(() {
        _cities = results;
        _searchingCities = false;
      });
    } catch (_) {
      if (!mounted || query != _cityController.text.trim()) return;
      setState(() {
        _cities = [];
        _searchingCities = false;
        _error = 'Could not search cities. Check your connection.';
      });
    }
  }

  Future<void> _findPlants() async {
    final city = _selectedCity;
    if (city == null) return;
    setState(() {
      _fetching = true;
      _error = null;
      _weather = null;
      _plants = [];
    });
    try {
      final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': city.latitude.toString(),
        'longitude': city.longitude.toString(),
        'daily':
            'precipitation_sum,temperature_2m_mean,shortwave_radiation_sum',
        'hourly': 'relative_humidity_2m',
        'forecast_days': '7',
        'timezone': 'auto',
      });
      final response = await http.get(uri).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) throw const FormatException();
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final daily = data['daily'] as Map<String, dynamic>? ?? {};
      final hourly = data['hourly'] as Map<String, dynamic>? ?? {};
      final humidity = _average(hourly['relative_humidity_2m']);
      if (!mounted) return;
      setState(() {
        _weather = {
          'rain': _average(daily['precipitation_sum']),
          'temperature': _average(daily['temperature_2m_mean']),
          'radiation': _average(daily['shortwave_radiation_sum']),
          'humidity': humidity == 0 ? 60 : humidity,
        };
        _plants = _samplePlants;
        _fetching = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _fetching = false;
          _error = 'Could not load local weather. Please try again.';
        });
      }
    }
  }

  double _average(dynamic values) {
    if (values is! List) return 0;
    final numbers = values.whereType<num>().toList();
    if (numbers.isEmpty) return 0;
    return numbers.reduce((a, b) => a + b) / numbers.length;
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: AppColors.line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFFE9EEE3),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.local_florist_outlined,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Find plants for your city',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Recommendations shaped by local weather',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppColors.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _cityController,
          onChanged: _onCityChanged,
          decoration: InputDecoration(
            hintText: 'Search a city, e.g. Jakarta',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchingCities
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
        if (_cities.isNotEmpty) ...[
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(
              children: [
                for (final city in _cities)
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.location_city_outlined),
                    title: Text(city.label),
                    onTap: () {
                      _debounce?.cancel();
                      _cityController.text = city.label;
                      setState(() {
                        _selectedCity = city;
                        _cities = [];
                        _searchingCities = false;
                        _error = null;
                      });
                    },
                  ),
              ],
            ),
          ),
        ],
        if (_selectedCity != null) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.place_outlined,
                size: 17,
                color: AppColors.primary,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  _selectedCity!.label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: _fetching ? null : _findPlants,
                icon: _fetching
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.spa_outlined, size: 18),
                label: Text(_fetching ? 'Finding…' : 'Find plants'),
              ),
            ],
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(
            _error!,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.danger),
          ),
        ],
        if (_weather != null) ...[
          const SizedBox(height: 14),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              _WeatherChip(
                'Rain',
                '${_weather!['rain']!.toStringAsFixed(1)} mm/day',
              ),
              _WeatherChip(
                'Temp',
                '${_weather!['temperature']!.toStringAsFixed(1)} °C',
              ),
              _WeatherChip(
                'Sun',
                '${_weather!['radiation']!.toStringAsFixed(1)} MJ/m²',
              ),
              _WeatherChip(
                'Humidity',
                '${_weather!['humidity']!.toStringAsFixed(0)}%',
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Plant suggestions',
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                'Sample data',
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: AppColors.muted),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 252,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _plants.length,
              separatorBuilder: (_, _) => const SizedBox(width: 11),
              itemBuilder: (context, index) =>
                  _PlantCard(plant: _plants[index]),
            ),
          ),
        ],
      ],
    ),
  );
}

class _WeatherChip extends StatelessWidget {
  final String label;
  final String value;
  const _WeatherChip(this.label, this.value);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: AppColors.primary,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Text(
      '$label · $value',
      style: const TextStyle(
        color: AppColors.onPrimary,
        fontSize: 11,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class _PlantCard extends StatelessWidget {
  final _PlantSuggestion plant;
  const _PlantCard({required this.plant});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 218,
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F8F2),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 92,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFFE9EEE3),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(plant.icon, size: 36, color: AppColors.primary),
          ),
          const SizedBox(height: 11),
          Text(
            plant.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 5),
          Expanded(
            child: Text(
              plant.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.muted, height: 1.35),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Water ${plant.watering} · ${plant.sunlight}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: AppColors.ink),
          ),
        ],
      ),
    ),
  );
}

class _PlantSuggestion {
  final String name;
  final String description;
  final String watering;
  final String sunlight;
  final IconData icon;
  const _PlantSuggestion({
    required this.name,
    required this.description,
    required this.watering,
    required this.sunlight,
    required this.icon,
  });
}
