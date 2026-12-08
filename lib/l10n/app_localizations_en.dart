// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'ஓணப்பந்து';

  @override
  String get appTagline => '7-a-side ball game scorer';

  @override
  String get signIn => 'Sign in';

  @override
  String get signInSubtitle => 'Sign in to score and stream matches';

  @override
  String get signInButton => 'Sign in';

  @override
  String get emailAddress => 'Email address';

  @override
  String get password => 'Password';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get dontHaveAccount => 'Don\'t have an account?';

  @override
  String get createOne => 'Create one';

  @override
  String get enterEmail => 'Enter your email';

  @override
  String get enterPassword => 'Enter your password';

  @override
  String get register => 'Create Account';

  @override
  String get registerSubtitle => 'Join and start scoring matches';

  @override
  String get registerButton => 'Create account';

  @override
  String get fullName => 'Full name';

  @override
  String get confirmPassword => 'Confirm password';

  @override
  String get alreadyHaveAccount => 'Already have an account?';

  @override
  String get enterName => 'Enter your name';

  @override
  String get passwordsDoNotMatch => 'Passwords do not match';

  @override
  String get resetPassword => 'Reset Password';

  @override
  String get resetPasswordSubtitle =>
      'Enter your email and we\'ll send a reset link';

  @override
  String get sendResetLink => 'Send Reset Link';

  @override
  String get rememberPassword => 'Remember your password?';

  @override
  String get checkInbox => 'Check your inbox';

  @override
  String checkInboxSubtitle(String email) {
    return 'A password reset link has been sent to\n$email';
  }

  @override
  String get backToSignIn => 'Back to Sign In';

  @override
  String get whatWouldYouLikeToDo => 'What would you like to do?';

  @override
  String get newMatch => 'New Match';

  @override
  String get newMatchSubtitle =>
      'Set up teams, do the toss, and start scoring a live match';

  @override
  String get matchHistory => 'Match History';

  @override
  String get matchHistorySubtitle =>
      'Browse completed matches and view ball-by-ball scorecards';

  @override
  String get liveMatches => 'Live Matches';

  @override
  String get noLiveMatches => 'No live matches right now';

  @override
  String get watchLive => 'Watch Live';

  @override
  String get score => 'Score';

  @override
  String get completedMatches => 'Completed matches';

  @override
  String get noMatchesYet => 'No matches yet';

  @override
  String get createMatchToStart => 'Create a match to get started';

  @override
  String get createMatch => 'Create Match';

  @override
  String get setupTeamA => 'Set up Team A';

  @override
  String get setupTeamB => 'Set up Team B';

  @override
  String get teamName => 'Team name';

  @override
  String player(int number) {
    return 'Player $number';
  }

  @override
  String get next => 'Next — Team B';

  @override
  String get startMatch => 'Start Match';

  @override
  String get enterTeamName => 'Enter team name';

  @override
  String get enterPlayerName => 'Please enter your name';

  @override
  String get toss => 'Toss';

  @override
  String get tossSubtitle => 'Decide who shoots first';

  @override
  String get tossWinner => 'Who won the toss?';

  @override
  String get shootFirst => 'Shoot first';

  @override
  String get defendFirst => 'Defend first';

  @override
  String get startInnings => 'Start Innings';

  @override
  String innings(int number) {
    return 'Innings $number';
  }

  @override
  String get pointName1 => 'Ootrai';

  @override
  String get pointName2 => 'Irattai';

  @override
  String get pointName3 => 'Murukki';

  @override
  String get pointName4 => 'Thalam';

  @override
  String get pointName5 => 'Kaavadi';

  @override
  String get pointName6 => 'Oottam';

  @override
  String get pointName7 => 'Pattam';

  @override
  String outsCount(int count, int total) {
    return '$count / $total out';
  }

  @override
  String get shooting => 'Shooting';

  @override
  String get nowShooting => 'Now Shooting';

  @override
  String get striker => '⚡ Striker';

  @override
  String get pointProgress => 'Point progress';

  @override
  String get recordThisBall => 'Record this ball:';

  @override
  String get notDefended => 'NOT DEFENDED';

  @override
  String get ballGotThrough => 'Ball got through';

  @override
  String get defended => 'DEFENDED';

  @override
  String get ballWasBlocked => 'Ball was blocked';

  @override
  String moreNotDefended(int count) {
    return '🔥  $count more not-defended = Point!';
  }

  @override
  String hintFirstBall(int count) {
    return '$count not-defended in a row = 1 point';
  }

  @override
  String allPlayers(String team) {
    return 'All Players — $team';
  }

  @override
  String get liveView => 'Live view';

  @override
  String get out => 'OUT';

  @override
  String get matchResult => 'Match Result';

  @override
  String get winner => '🏆 Winner';

  @override
  String get teams => 'Teams';

  @override
  String get ballByBall => 'Ball by Ball';

  @override
  String get defended_event => 'Defended';

  @override
  String get notDefended_event => 'Not Defended';

  @override
  String get point => 'POINT';

  @override
  String get matchNotFound => 'Match not found';

  @override
  String error(String message) {
    return 'Error: $message';
  }

  @override
  String get language => 'Language';

  @override
  String get english => 'English';

  @override
  String get tamil => 'தமிழ்';

  @override
  String get malayalam => 'മലയാളം';

  @override
  String get createTeam => 'Create Team';

  @override
  String get createTeamSubtitle => 'Build your squad of 7';

  @override
  String get myTeams => 'My Teams';

  @override
  String get myTeamsSubtitle => 'Your saved squads';

  @override
  String get noTeamsYet => 'No teams yet';

  @override
  String get createFirstTeam => 'Create your first team to get started';

  @override
  String get teamNameLabel => 'Team Name';

  @override
  String get teamNameHint => 'e.g. Thunder Hawks';

  @override
  String get selectCaptain => 'Select Captain';

  @override
  String get captain => 'Captain';

  @override
  String playerSlot(int number) {
    return 'Player $number';
  }

  @override
  String get searchPlayers => 'Search registered players…';

  @override
  String get chooseFromList => 'Choose from list';

  @override
  String get orTypeManually => 'or type manually';

  @override
  String get registeredUsers => 'Registered Players';

  @override
  String get noUsersFound => 'No players found';

  @override
  String get teamCreated => 'Team created!';

  @override
  String get fillAllPlayers => 'Fill all 7 player names';

  @override
  String get enterTeamNameError => 'Enter a team name';

  @override
  String get deleteTeam => 'Delete Team';

  @override
  String get confirmDelete => 'Delete this team?';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get profileSetupTitle => 'Complete Your Profile';

  @override
  String get profileSetupSubtitle => 'Tell us a bit about yourself';

  @override
  String get playerNameLabel => 'Player Name';

  @override
  String get playerNameHint => 'Enter your full name';

  @override
  String get mobileNumberLabel => 'Mobile Number';

  @override
  String get mobileNumberHint => 'Enter 10-digit number';

  @override
  String get locationLabel => 'Location';

  @override
  String get locationHint => 'City or district';

  @override
  String get completeSetup => 'Let\'s Play!';

  @override
  String get profileSaved => 'Profile saved!';

  @override
  String get enterValidMobile => 'Enter a valid 10-digit number';

  @override
  String get enterLocation => 'Please enter your location';

  @override
  String get somethingWentWrong => 'Something went wrong. Please try again.';

  @override
  String get incorrectCredentials =>
      'Incorrect email or password. Please try again.';

  @override
  String get emailAlreadyInUse => 'This email is already registered.';

  @override
  String get weakPassword => 'Password is too weak. Use at least 6 characters.';

  @override
  String get invalidEmail => 'Please enter a valid email address.';

  @override
  String get tooManyRequests => 'Too many attempts. Please try again later.';

  @override
  String get noInternet => 'No internet connection. Please check your network.';

  @override
  String get accountDisabled =>
      'This account has been disabled. Contact support.';

  @override
  String get editProfile => 'Edit Profile';

  @override
  String get editProfileSubtitle => 'Update your player details';

  @override
  String get saveChanges => 'Save Changes';

  @override
  String get undoLastBall => 'Undo';

  @override
  String get undoLastBallSublabel => 'Last ball';

  @override
  String get nothingToUndo => 'Nothing to undo';

  @override
  String get myStats => 'My Stats';

  @override
  String get matchesPlayed => 'Played';

  @override
  String get won => 'Won';

  @override
  String get lost => 'Lost';

  @override
  String get winRate => 'Win%';

  @override
  String get pointsFor => 'Pts For';

  @override
  String get pointsAgainst => 'Pts Against';

  @override
  String get noMatchesYet2 => 'No matches found yet';

  @override
  String get teamStats => 'Team Stats';

  @override
  String get editTeam => 'Edit Team';

  @override
  String get saveTeam => 'Save Team';

  @override
  String get playerProfile => 'Player Profile';

  @override
  String get tapToSetCaptain => 'Tap to set captain';

  @override
  String get editMode => 'Edit mode';

  @override
  String get pauseMatch => 'Pause Match';

  @override
  String get resumeMatch => 'Resume Match';

  @override
  String get matchPaused => 'Match is paused';

  @override
  String targetBanner(int count) {
    return 'Need $count more to win';
  }

  @override
  String chasingTeam(String team) {
    return 'Chasing: $team';
  }

  @override
  String watchCount(int count) {
    return '$count watching';
  }

  @override
  String get leaderboard => 'Leaderboard';

  @override
  String get leaderboardSubtitle => 'Top performers';

  @override
  String get mostWins => 'Most Wins';

  @override
  String get mostPlayed => 'Most Played';

  @override
  String get noLeaderboardData => 'No data yet';

  @override
  String get shareScorecard => 'Share Scorecard';

  @override
  String get sharingScorecard => 'Sharing...';

  @override
  String get headToHead => 'Head to Head';

  @override
  String headToHeadVs(String a, String b) {
    return '$a vs $b';
  }

  @override
  String get noH2HData => 'No head-to-head data yet';

  @override
  String get tournaments => 'Tournaments';

  @override
  String get tournamentSubtitle => 'Organise competitions';

  @override
  String get openTournaments => 'Open';

  @override
  String get activeTournaments => 'Active';

  @override
  String get completedTournaments => 'Completed';

  @override
  String get createTournament => 'Create Tournament';

  @override
  String get joinTournament => 'Join Tournament';

  @override
  String get tournamentFormat => 'Format';

  @override
  String get knockout => 'Knockout';

  @override
  String get roundRobin => 'Round Robin';

  @override
  String get startTournament => 'Start Tournament';

  @override
  String teamsCount(int count) {
    return '$count teams';
  }

  @override
  String get standings => 'Standings';

  @override
  String get played => 'P';

  @override
  String get points => 'Pts';

  @override
  String get watchAdUnlock => 'Watch a short ad to unlock';

  @override
  String get removeAdsHour => 'Remove ads for 1 hour';

  @override
  String adFreeActive(int minutes) {
    return 'Ad-free for $minutes more min';
  }

  @override
  String get detailedStats => 'Detailed stats';

  @override
  String get avgPointsPerMatch => 'Avg points / match';

  @override
  String get pointDifference => 'Point difference';

  @override
  String get teamLimitTitle => 'Team limit reached';

  @override
  String teamLimitBody(int count) {
    return 'You can keep $count teams for free. Watch a short ad to create more teams for 24 hours.';
  }

  @override
  String get adNotAvailable =>
      'No ad is available right now. Please try again in a moment.';

  @override
  String get unlockedThanks => 'Unlocked. Thanks for supporting the app!';

  @override
  String get tournamentLimitTitle => 'Tournament limit reached';

  @override
  String tournamentLimitBody(int count) {
    return 'You can create $count tournaments for free. Watch a short ad to create more for 24 hours.';
  }

  @override
  String get periodAllTime => 'All time';

  @override
  String get periodThisMonth => 'This month';

  @override
  String get periodThisWeek => 'This week';

  @override
  String get exportCsv => 'Export as CSV';

  @override
  String get sudokuTitle => 'Play Sudoku';

  @override
  String get sudokuSubtitle => '1 free hint · 3 lives · watch an ad for more';

  @override
  String get sudokuHintFree => 'Free hint';

  @override
  String get sudokuHintAd => 'Hint · watch ad';

  @override
  String get sudokuNewGame => 'New game';

  @override
  String get sudokuEasy => 'Easy';

  @override
  String get sudokuMedium => 'Medium';

  @override
  String get sudokuHard => 'Hard';

  @override
  String get sudokuExtraHard => 'Extra hard';

  @override
  String get sudokuExpert => 'Expert';

  @override
  String get sudokuExtreme => 'Extreme';

  @override
  String get walletTitle => 'coins';

  @override
  String get dailyCheckin => 'Daily check-in';

  @override
  String claimCoins(int n) {
    return 'Claim +$n coins';
  }

  @override
  String claimDouble(int n) {
    return 'Claim ×2 (+$n) · watch ad';
  }

  @override
  String get claimedToday => 'Claimed · come back tomorrow';

  @override
  String get moreCoins => 'Earn more coins';

  @override
  String watchForCoins(int n) {
    return 'Watch ad · +$n coins';
  }

  @override
  String adsLeftToday(int n) {
    return '$n left today';
  }

  @override
  String get coinsEarnHint =>
      'Earn coins from daily check-in, solving Sudoku and optional ads. Spend them to unlock extras without an ad.';

  @override
  String coinsEarned(int n) {
    return '+$n coins';
  }

  @override
  String get unlockChooseTitle => 'Unlock this';

  @override
  String unlockChooseBody(int n) {
    return 'Watch a short ad or spend coins (you have $n).';
  }

  @override
  String unlockNotEnoughCoins(int cost, int balance) {
    return 'Watch a short ad, or earn coins: you need $cost, you have $balance.';
  }

  @override
  String spendCoins(int n) {
    return '$n coins';
  }

  @override
  String get watchAd => 'Watch ad';

  @override
  String get sudokuDaily => 'Daily';

  @override
  String get sudokuDailyDone => 'Daily done';

  @override
  String sudokuStreak(int n) {
    return 'Streak: $n';
  }

  @override
  String sudokuStash(int h, int l) {
    return 'Saved: $h hints, $l lives';
  }

  @override
  String get sudokuBonus => 'Bonus · watch ad';

  @override
  String sudokuDailySolvedBody(int n) {
    return 'Daily challenge complete! Streak: $n. Watch an ad to save 2 hints and 1 life for later.';
  }

  @override
  String sudokuHintSaved(int n) {
    return 'Use saved hint ($n)';
  }

  @override
  String get sponsorPresented => 'Presented by';

  @override
  String get themeColors => 'App colours';

  @override
  String get themeColorsBody =>
      'Pick any two colours for the header gradient, preview them free, then watch a short ad to apply. Each colour change needs an ad.';

  @override
  String get themeColorsUnlock => 'Watch ad to apply colours';

  @override
  String get themeColorFirst => 'Colour 1 (dark end)';

  @override
  String get themeColorSecond => 'Colour 2 (bright end)';

  @override
  String get themePresets => 'Presets';

  @override
  String get themeApply => 'Apply';

  @override
  String get themeReset => 'Reset to green';

  @override
  String get sudokuGameOverTitle => 'Out of lives';

  @override
  String get sudokuGameOverBody =>
      'Watch a short ad to get an extra life and keep playing, or start a new game.';

  @override
  String get sudokuExtraLife => 'Extra life · watch ad';

  @override
  String get sudokuSolvedTitle => 'Solved!';

  @override
  String get sudokuSolvedBody => 'Great job! You solved the puzzle.';

  @override
  String get sudokuErase => 'Erase';

  @override
  String get sudokuLives => 'Lives';

  @override
  String get sudokuPickCell => 'Tap a cell first';
}
