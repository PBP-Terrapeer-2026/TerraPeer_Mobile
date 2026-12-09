import '../../../../core/network/api_exception.dart';
import '../../domain/entities/check_in.dart';
import '../../domain/entities/plant.dart';
import '../../domain/entities/plant_photo.dart';
import '../../domain/entities/plant_recap.dart';
import '../../domain/entities/plant_stats.dart';
import '../../domain/entities/species_suggestion.dart';

/// Converts My Plants API JSON into domain entities. A malformed response
/// throws [ApiException] so the page shows a normal error, not a crash.
class MyPlantsJson {
  MyPlantsJson._();

  static Map<String, dynamic> object(dynamic json) {
    if (json is Map<String, dynamic>) return json;
    throw const ApiException(message: 'Respons server tidak valid.');
  }

  static List<Map<String, dynamic>> list(dynamic json) {
    if (json is List) return [for (final item in json) object(item)];
    throw const ApiException(message: 'Respons server tidak valid.');
  }

  static DateTime date(dynamic value) {
    final parsed = value is String ? DateTime.tryParse(value) : null;
    if (parsed == null) {
      throw const ApiException(message: 'Tanggal dari server tidak valid.');
    }
    return parsed;
  }

  static int integer(dynamic value, [int fallback = 0]) =>
      value is int ? value : fallback;

  /// Text field; missing means [fallback], any other type is a bad response.
  static String text(dynamic value, [String fallback = '']) =>
      optText(value) ?? fallback;

  static String? optText(dynamic value) {
    if (value == null || value is String) return value as String?;
    throw const ApiException(message: 'Respons server tidak valid.');
  }

  static int? optInt(dynamic value) {
    if (value == null || value is int) return value as int?;
    throw const ApiException(message: 'Respons server tidak valid.');
  }

  /// Date only (`2026-12-09`), as Django `DateField` expects.
  static String formatDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static Plant plant(dynamic json) {
    final j = object(json);
    return Plant(
      id: integer(j['id']),
      name: text(j['name']),
      speciesName: text(j['species_name']),
      plantedOn: date(j['planted_on']),
      stage: GrowthStage.fromValue(optText(j['growth_stage'])),
      daysGrowing: integer(j['days_growing']),
      notes: text(j['notes']),
      perenualSpeciesId: optInt(j['perenual_species_id']),
      coverPhotoUrl: optText(j['cover_photo_url']),
      latestCondition: PlantCondition.fromValue(optText(j['latest_condition'])),
      photoCount: integer(j['photo_count']),
      checkInCount: integer(j['check_in_count']),
    );
  }

  static Map<String, String> draftFields(PlantDraft draft) => {
    'name': draft.name.trim(),
    'species_name': draft.speciesName.trim(),
    'planted_on': formatDate(draft.plantedOn),
    'notes': draft.notes.trim(),
    if (draft.perenualSpeciesId != null)
      'perenual_species_id': '${draft.perenualSpeciesId}',
  };

  /// JSON body for PUT; a missing catalogue id is sent as null to clear it.
  static Map<String, dynamic> draftJson(PlantDraft draft) => {
    ...draftFields(draft),
    'perenual_species_id': draft.perenualSpeciesId,
  };

  static PlantPhoto photo(dynamic json) {
    final j = object(json);
    return PlantPhoto(
      id: integer(j['id']),
      url: text(j['url']),
      stage: GrowthStage.fromValue(optText(j['stage'])),
      kind: PhotoKind.fromValue(optText(j['kind'])),
      caption: text(j['caption']),
      day: integer(j['day']),
      createdAt: date(j['created_at']),
    );
  }

  static CheckIn checkIn(dynamic json) {
    final j = object(json);
    final condition = PlantCondition.fromValue(optText(j['condition']));
    if (condition == null) {
      throw const ApiException(message: 'Kondisi dari server tidak dikenal.');
    }
    final createdAt = date(j['created_at']);
    return CheckIn(
      id: integer(j['id']),
      condition: condition,
      note: text(j['note']),
      checkedOn: j['checked_on'] == null ? createdAt : date(j['checked_on']),
      createdAt: createdAt,
    );
  }

  static PlantStats stats(dynamic json) {
    final j = object(json);
    return PlantStats(
      total: integer(j['total']),
      active: integer(j['active']),
      finished: integer(j['finished']),
      needsAttention: integer(j['needs_attention']),
    );
  }

  static SpeciesSuggestion species(dynamic json) {
    final j = object(json);
    return SpeciesSuggestion(
      id: integer(j['id']),
      name: text(j['name']),
      scientificName: text(j['scientific_name']),
    );
  }

  static StageSegment _segment(Map<String, dynamic> j) => StageSegment(
    stage: GrowthStage.fromValue(optText(j['stage'])),
    start: j['start'] == null ? DateTime(1970) : date(j['start']),
    days: integer(j['days']),
  );

  static PlantRecap recap(dynamic json) {
    final j = object(json);
    final longest = j['longest_stage'];
    final healthy = j['healthy_pct'];
    return PlantRecap(
      plant: plant(j['plant']),
      finished: j['finished'] == true,
      totalDays: integer(j['total_days']),
      stagesReached: integer(j['stages_reached']),
      photoCount: integer(j['photo_count']),
      segments: [for (final s in list(j['segments'] ?? const [])) _segment(s)],
      longestStage: longest is Map<String, dynamic> ? _segment(longest) : null,
      chapters: [
        for (final c in list(j['chapters'] ?? const []))
          RecapChapter(
            stage: GrowthStage.fromValue(optText(c['stage'])),
            day: integer(c['day']),
            photos: [for (final p in list(c['photos'] ?? const [])) photo(p)],
          ),
      ],
      firstPhoto: j['first_photo'] == null ? null : photo(j['first_photo']),
      lastPhoto: j['last_photo'] == null ? null : photo(j['last_photo']),
      checkInTotal: integer(j['check_in_total']),
      healthyPercent: healthy is num ? healthy.round() : null,
      conditions: [
        for (final c in list(j['conditions'] ?? const []))
          if (PlantCondition.fromValue(optText(c['value']))
              case final condition?)
            ConditionCount(condition: condition, count: integer(c['count'])),
      ],
    );
  }
}
