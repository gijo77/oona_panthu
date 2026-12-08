/// How a match is decided.
///
/// * [pattam] — first team to [AppConstants] points-to-win (7) wins; a series
///   is best-of-N Pattams.
/// * [murai] — each team bats a fixed number of innings (Murai, 3–7); the team
///   with more total points wins and a level score is a draw.
enum MatchFormat {
  pattam,
  murai;

  static MatchFormat fromString(String? s) =>
      s == 'murai' ? MatchFormat.murai : MatchFormat.pattam;
}

/// The ball used for the match.
enum BallType {
  leather,
  cloth,
  rubber;

  static BallType? fromString(String? s) {
    for (final b in BallType.values) {
      if (b.name == s) return b;
    }
    return null;
  }
}

const int kMinMurai = 3;
const int kMaxMurai = 7;
