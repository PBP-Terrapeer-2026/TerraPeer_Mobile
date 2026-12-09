import 'plant.dart';

/// A one-tap daily record of how the plant looks (one per plant per day).
class CheckIn {
  /// Negative while an optimistic check-in waits for the server.
  final int id;
  final PlantCondition condition;
  final String note;
  final DateTime checkedOn;
  final DateTime createdAt;

  const CheckIn({
    required this.id,
    required this.condition,
    required this.note,
    required this.checkedOn,
    required this.createdAt,
  });

  bool get isPending => id < 0;
}
