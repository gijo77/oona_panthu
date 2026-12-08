/// One knockout-stage fixture to create after the league stage of a
/// League + Knockout tournament. Pure data so it can be unit-tested.
class KnockoutSlot {
  const KnockoutSlot({
    required this.key,
    required this.round,
    required this.slot,
    this.teamA,
    this.teamB,
    this.isThirdPlace = false,
    this.winnerNextKey,
    this.winnerNextSide,
    this.loserNextKey,
    this.loserNextSide,
  });

  /// Stable key used to wire `winnerNext` / `loserNext` pointers.
  final String key;
  final int round;
  final int slot;
  final String? teamA;
  final String? teamB;
  final bool isThirdPlace;
  final String? winnerNextKey;
  final String? winnerNextSide; // 'A' | 'B'
  final String? loserNextKey;
  final String? loserNextSide;
}

/// Builds the knockout stage from the league ranking (best first).
///
/// * 4+ teams: semi-finals 1v4 and 2v3 in round 2, final in round 3, and (if
///   [withThirdPlace]) a 3rd-place playoff between the semi-final losers.
/// * 2–3 teams: top two meet in a round-2 final.
/// * fewer than 2 teams: no knockout stage.
List<KnockoutSlot> leagueKnockoutPlan({
  required List<String> leagueRanking,
  required bool withThirdPlace,
}) {
  final r = leagueRanking;
  if (r.length < 2) return const [];
  if (r.length < 4) {
    return [KnockoutSlot(key: 'final', round: 2, slot: 0, teamA: r[0], teamB: r[1])];
  }
  return [
    KnockoutSlot(
      key: 'sf1', round: 2, slot: 0, teamA: r[0], teamB: r[3],
      winnerNextKey: 'final', winnerNextSide: 'A',
      loserNextKey: withThirdPlace ? 'third' : null,
      loserNextSide: withThirdPlace ? 'A' : null,
    ),
    KnockoutSlot(
      key: 'sf2', round: 2, slot: 1, teamA: r[1], teamB: r[2],
      winnerNextKey: 'final', winnerNextSide: 'B',
      loserNextKey: withThirdPlace ? 'third' : null,
      loserNextSide: withThirdPlace ? 'B' : null,
    ),
    const KnockoutSlot(key: 'final', round: 3, slot: 0),
    if (withThirdPlace)
      const KnockoutSlot(key: 'third', round: 3, slot: 0, isThirdPlace: true),
  ];
}
