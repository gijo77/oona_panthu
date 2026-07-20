import '../../../l10n/app_localizations.dart';
import '../constants/app_constants.dart';

/// Localized name for point [n] (1-indexed, 1..[AppConstants.pointsToWin]).
///
/// The 7 points are the defining feature of the game — every 3 consecutive
/// not-defended balls by a striker wins one, named (in order): Single,
/// Double, Twist, Rhythm, Kavadi, Run, Kite (Tamil: ஒற்றை, இரட்டை, முறுக்கி,
/// தாளம், காவடி, ஓட்டம், பட்டம்).
String pointName(AppLocalizations l, int n) {
  switch (n) {
    case 1:
      return l.pointName1;
    case 2:
      return l.pointName2;
    case 3:
      return l.pointName3;
    case 4:
      return l.pointName4;
    case 5:
      return l.pointName5;
    case 6:
      return l.pointName6;
    case 7:
      return l.pointName7;
    default:
      return '$n';
  }
}

/// Name of the point a team on [score] is currently chasing (score + 1).
/// Null once the team has already reached the winning score.
String? chasingPointName(AppLocalizations l, int score) =>
    score < AppConstants.pointsToWin ? pointName(l, score + 1) : null;

/// Name of the highest point a team on [score] has already completed.
/// Null when the team hasn't scored a point yet.
String? completedPointName(AppLocalizations l, int score) =>
    score > 0 ? pointName(l, score) : null;
