import '../../domain/entities/journal_entry.dart';

class JournalEntryModel {
  const JournalEntryModel._();

  static JournalEntry fromJson(Map<String, dynamic> json) {
    final rawQty = json['harvest_quantity'];
    double? quantity;
    if (rawQty is num) {
      quantity = rawQty.toDouble();
    } else if (rawQty is String && rawQty.trim().isNotEmpty) {
      quantity = double.tryParse(rawQty.trim());
    }

    return JournalEntry(
      id: (json['id'] as num).toInt(),
      plantId: (json['plant'] as num?)?.toInt(),
      plantName: (json['plant_name'] as String?) ?? '',
      plantSpecies: (json['plant_species'] as String?) ?? '',
      plantStage: (json['plant_stage'] as String?) ?? '',
      entryDate: _parseDate(json['entry_date']),
      entryType: JournalEntryType.fromApi(json['entry_type'] as String?),
      title: (json['title'] as String?) ?? '',
      notes: (json['notes'] as String?) ?? '',
      condition: JournalPlantCondition.fromApi(json['condition'] as String?),
      harvestQuantity: quantity,
      harvestUnit: (json['harvest_unit'] as String?) ?? '',
      weatherCondition: JournalWeatherCondition.fromApi(
        json['weather_condition'] as String?,
      ),
      weatherSummary: (json['weather_summary'] as String?) ?? '',
      createdAt: _parseDateTime(json['created_at']),
      updatedAt: _parseDateTime(json['updated_at']),
    );
  }

  static Map<String, dynamic> toPayloadJson(JournalEntryDraft draft) {
    return {
      'plant': draft.plantId,
      'entry_date': formatDate(draft.entryDate),
      'entry_type': draft.entryType.apiValue,
      'title': draft.title.trim(),
      'notes': draft.notes.trim(),
      'condition': draft.condition?.apiValue ?? '',
      'harvest_quantity': draft.entryType == JournalEntryType.harvest
          ? draft.harvestQuantity
          : null,
      'harvest_unit': draft.entryType == JournalEntryType.harvest
          ? draft.harvestUnit.trim()
          : '',
      'weather_condition': draft.weatherCondition?.apiValue ?? '',
      'weather_summary': draft.weatherSummary.trim(),
    };
  }

  static String formatDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static DateTime _parseDate(dynamic raw) {
    if (raw is String && raw.isNotEmpty) {
      final parsed = DateTime.tryParse(raw);
      if (parsed != null) {
        return DateTime(parsed.year, parsed.month, parsed.day);
      }
    }
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  static DateTime _parseDateTime(dynamic raw) {
    if (raw is String && raw.isNotEmpty) {
      final parsed = DateTime.tryParse(raw);
      if (parsed != null) return parsed.toLocal();
    }
    return DateTime.now();
  }
}
