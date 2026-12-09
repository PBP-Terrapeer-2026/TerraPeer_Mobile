/// Totals shown above the plant list (`GET /my-plants/stats/`).
class PlantStats {
  final int total;
  final int active;
  final int finished;
  final int needsAttention;

  const PlantStats({
    required this.total,
    required this.active,
    required this.finished,
    required this.needsAttention,
  });

  static const empty = PlantStats(
    total: 0,
    active: 0,
    finished: 0,
    needsAttention: 0,
  );
}
