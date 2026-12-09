import 'plant.dart';

enum PlantStatusFilter { all, active, finished }

enum HealthFilter { all, attention, normal }

enum PlantSort {
  newest('-created_at', 'Terbaru ditambahkan'),
  name('name', 'Nama (A-Z)'),
  plantedRecent('-planted_on', 'Tanggal tanam terbaru'),
  plantedOldest('planted_on', 'Tanggal tanam terlama');

  final String value;
  final String label;

  const PlantSort(this.value, this.label);
}

/// Search, filters and sort of the plant list. Sent to the server as query
/// parameters, so filtering stays correct however many plants there are.
class PlantQuery {
  final String search;
  final PlantStatusFilter status;
  final GrowthStage? stage;
  final HealthFilter health;
  final PlantSort sort;

  const PlantQuery({
    this.search = '',
    this.status = PlantStatusFilter.all,
    this.stage,
    this.health = HealthFilter.all,
    this.sort = PlantSort.newest,
  });

  bool get hasFilters =>
      search.trim().isNotEmpty || status != PlantStatusFilter.all || stage != null || health != HealthFilter.all;

  PlantQuery copyWith({
    String? search,
    PlantStatusFilter? status,
    GrowthStage? stage,
    bool clearStage = false,
    HealthFilter? health,
    PlantSort? sort,
  }) {
    return PlantQuery(
      search: search ?? this.search,
      status: status ?? this.status,
      stage: clearStage ? null : (stage ?? this.stage),
      health: health ?? this.health,
      sort: sort ?? this.sort,
    );
  }

  Map<String, String> toQueryParameters() => {
        if (search.trim().isNotEmpty) 'search': search.trim(),
        if (status != PlantStatusFilter.all) 'status': status.name,
        if (stage != null) 'stage': stage!.value,
        if (health != HealthFilter.all) 'health': health.name,
        'ordering': sort.value,
      };

  @override
  bool operator ==(Object other) =>
      other is PlantQuery &&
      other.search == search &&
      other.status == status &&
      other.stage == stage &&
      other.health == health &&
      other.sort == sort;

  @override
  int get hashCode => Object.hash(search, status, stage, health, sort);
}
