import 'checkers_position.dart';

/// Tracks draw conditions for the offline game:
/// * threefold repetition of the same position (pieces + side to move);
/// * 15 moves by each side (30 plies) with kings only and no captures.
class DrawTracker {
  const DrawTracker({
    this.positionCounts = const <String, int>{},
    this.quietKingPlies = 0,
  });

  final Map<String, int> positionCounts;
  final int quietKingPlies;

  static const int repetitionLimit = 3;
  static const int kingMoveLimit = 30;

  factory DrawTracker.initial() => const DrawTracker();

  DrawTracker record(
    List<String> cells,
    String turn, {
    required bool capture,
    required bool movedMan,
  }) {
    final key = '${CheckersPosition.signature(cells)}|$turn';
    final counts = Map<String, int>.of(positionCounts);
    counts[key] = (counts[key] ?? 0) + 1;

    final hasMen = cells.any((c) => c == 'w' || c == 'b');
    final quiet = (capture || movedMan || hasMen) ? 0 : quietKingPlies + 1;
    return DrawTracker(positionCounts: counts, quietKingPlies: quiet);
  }

  String? get drawReasonKey {
    if (positionCounts.values.any((count) => count >= repetitionLimit)) {
      return 'repetition';
    }
    if (quietKingPlies >= kingMoveLimit) return 'kingMoves';
    return null;
  }

  bool get isDraw => drawReasonKey != null;

  Map<String, dynamic> toJson() => {
    'positionCounts': positionCounts,
    'quietKingPlies': quietKingPlies,
  };

  factory DrawTracker.fromJson(Map<String, dynamic> json) {
    final raw = json['positionCounts'];
    final counts = <String, int>{};
    if (raw is Map) {
      raw.forEach((key, value) {
        if (value is num) counts[key.toString()] = value.toInt();
      });
    }
    return DrawTracker(
      positionCounts: counts,
      quietKingPlies: (json['quietKingPlies'] as num?)?.toInt() ?? 0,
    );
  }
}
