/// App-wide constants.
class AppConstants {
  AppConstants._();

  static const int playersPerTeam = 7;
  static const int squadSize = 9; // 7 starters + 2 substitutes
  static const int pointsToWin = 7;
  static const int consecutiveForPoint = 3;
  static const int defendedCountForOut = 1;

  /// Firebase Hosting base URL for the public live-score web viewer.
  static const String liveWebBaseUrl = 'https://onam-panthu.web.app';

  /// Public shareable live-score URL for a given match.
  static String liveScoreUrl(String matchId) => '$liveWebBaseUrl/?m=$matchId';
}
