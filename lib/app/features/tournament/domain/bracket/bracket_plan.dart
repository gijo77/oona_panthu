import 'dart:math' as math;

/// Pure computation of how a knockout bracket should be shaped for `teamCount`
/// teams. No Flutter / Firebase imports — used by both the fixture builder in
/// the repository and the Create page's bracket preview.
///
/// ## How byes work
/// When `teamCount` isn't a power of 2, the bracket "rounds up" to the next
/// power of 2 (`bracketSize`) and the difference (`byeCount`) is the number of
/// teams that skip round 1 and enter directly in round 2. After round 1 the
/// remaining field is always exactly `bracketSize / 2`, so rounds 2…final halve
/// cleanly with no further byes.
///
/// Byes are spread across round 2 fixtures as evenly as possible: even-indexed
/// round-2 slots get byes first, then odd-indexed. That keeps two byes from
/// landing in the same round-2 fixture unless we're forced to (only happens
/// when `byeCount > bracketSize / 4`, i.e. very lopsided counts like 5 teams).
class BracketPlan {
  const BracketPlan._({
    required this.teamCount,
    required this.bracketSize,
    required this.totalRounds,
    required this.byeCount,
    required this.round1Matches,
    required this.matchCountByRound,
  });

  /// Build a plan for `teamCount` teams. Throws [ArgumentError] for invalid input.
  factory BracketPlan.compute(int teamCount) {
    if (teamCount < 2) {
      throw ArgumentError.value(teamCount, 'teamCount', 'must be >= 2');
    }
    final bracketSize = _nextPowerOfTwo(teamCount);
    final totalRounds = _log2(bracketSize);
    final byeCount = bracketSize - teamCount;
    final round1Matches = teamCount - bracketSize ~/ 2;

    // matchCountByRound[r] = matches in round (r+1); index 0 == round 1.
    final counts = List<int>.generate(totalRounds, (i) {
      final round = i + 1;
      if (round == 1) return round1Matches;
      return bracketSize ~/ (1 << round);
    });

    return BracketPlan._(
      teamCount: teamCount,
      bracketSize: bracketSize,
      totalRounds: totalRounds,
      byeCount: byeCount,
      round1Matches: round1Matches,
      matchCountByRound: List.unmodifiable(counts),
    );
  }

  final int teamCount;

  /// Next power of 2 >= teamCount. The bracket is conceptually full at this size.
  final int bracketSize;

  /// Number of knockout rounds, including the final. = log2(bracketSize).
  final int totalRounds;

  /// Teams that skip round 1.
  final int byeCount;

  /// Number of matches in round 1 (preliminary round).
  final int round1Matches;

  /// Matches per round, indexed 0..totalRounds-1 (so [0] is round 1).
  final List<int> matchCountByRound;

  /// 1-indexed round number for the semi-final, or null if the bracket is so
  /// small that the round-1 match IS the final (e.g., 2 teams).
  int? get semiFinalRound => totalRounds >= 2 ? totalRounds - 1 : null;

  /// Whether a 3rd-place playoff between semi losers is structurally possible.
  /// Needs at least 4 teams so that two distinct semi-finals exist.
  bool get supportsThirdPlace => teamCount >= 4;

  /// Maximum number of prize positions this plan can resolve. Returns 4 when
  /// a 3rd-place playoff is possible (1st/2nd/3rd/4th), else 2 (1st/2nd).
  int get maxPrizeCount => supportsThirdPlace ? 4 : 2;

  /// Layout of round 2 entrants. `true` at index `i` means round-2 slot `i`
  /// is filled by a bye team; `false` means it's filled by a round-1 winner.
  ///
  /// Length is always `bracketSize / 2`. Sum of `true` values equals [byeCount].
  /// Byes are placed at even indices first, then odd, so the first
  /// `bracketSize/4` even slots are filled before any odd slot is used.
  List<bool> get round2IsBye {
    final r2Slots = bracketSize ~/ 2;
    final evenByes = math.min(byeCount, r2Slots ~/ 2);
    final oddByes = byeCount - evenByes;
    return List<bool>.generate(r2Slots, (i) {
      if (i.isEven) return (i ~/ 2) < evenByes;
      return ((i - 1) ~/ 2) < oddByes;
    });
  }

  /// Human label for a round given the plan, e.g. "Round of 16" / "Quarter-final".
  String roundLabel(int round) {
    if (round == totalRounds) return 'Final';
    if (round == totalRounds - 1) return 'Semi-final';
    if (round == totalRounds - 2) return 'Quarter-final';
    final remaining = bracketSize ~/ (1 << (round - 1));
    return 'Round of $remaining';
  }
}

int _nextPowerOfTwo(int n) {
  if (n < 1) return 1;
  var v = 1;
  while (v < n) {
    v <<= 1;
  }
  return v;
}

int _log2(int n) {
  var r = 0;
  var v = n;
  while (v > 1) {
    v >>= 1;
    r++;
  }
  return r;
}
