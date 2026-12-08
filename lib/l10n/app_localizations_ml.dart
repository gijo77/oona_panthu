// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Malayalam (`ml`).
class AppLocalizationsMl extends AppLocalizations {
  AppLocalizationsMl([String locale = 'ml']) : super(locale);

  @override
  String get appName => 'ஓணப்பந்து';

  @override
  String get appTagline => '7 പേർ കളിക്കുന്ന ഗെയിം സ്കോറർ';

  @override
  String get signIn => 'സൈൻ ഇൻ';

  @override
  String get signInSubtitle =>
      'മൽസരങ്ങൾ സ്കോർ ചെയ്യാനും കാണാനും സൈൻ ഇൻ ചെയ്യുക';

  @override
  String get signInButton => 'സൈൻ ഇൻ';

  @override
  String get emailAddress => 'ഇമെയിൽ വിലാസം';

  @override
  String get password => 'പാസ്‌വേഡ്';

  @override
  String get forgotPassword => 'പാസ്‌വേഡ് മറന്നോ?';

  @override
  String get dontHaveAccount => 'അക്കൗണ്ട് ഇല്ലേ?';

  @override
  String get createOne => 'ഉണ്ടാക്കൂ';

  @override
  String get enterEmail => 'ഇമെയിൽ നൽകുക';

  @override
  String get enterPassword => 'പാസ്‌വേഡ് നൽകുക';

  @override
  String get register => 'അക്കൗണ്ട് ഉണ്ടാക്കൂ';

  @override
  String get registerSubtitle => 'ചേർന്ന് മൽസരങ്ങൾ സ്കോർ ചെയ്യൂ';

  @override
  String get registerButton => 'അക്കൗണ്ട് ഉണ്ടാക്കൂ';

  @override
  String get fullName => 'പൂർണ്ണ പേര്';

  @override
  String get confirmPassword => 'പാസ്‌വേഡ് സ്ഥിരീകരിക്കുക';

  @override
  String get alreadyHaveAccount => 'ഇതിനകം അക്കൗണ്ട് ഉണ്ടോ?';

  @override
  String get enterName => 'പേര് നൽകുക';

  @override
  String get passwordsDoNotMatch => 'പാസ്‌വേഡുകൾ പൊരുത്തപ്പെടുന്നില്ല';

  @override
  String get resetPassword => 'പാസ്‌വേഡ് പുനഃസജ്ജമാക്കുക';

  @override
  String get resetPasswordSubtitle => 'ഇമെയിൽ നൽകൂ, ഞങ്ങൾ ഒരു ലിങ്ക് അയക്കും';

  @override
  String get sendResetLink => 'റീസെറ്റ് ലിങ്ക് അയക്കൂ';

  @override
  String get rememberPassword => 'പാസ്‌വേഡ് ഓർമ്മയുണ്ടോ?';

  @override
  String get checkInbox => 'ഇൻബോക്സ് നോക്കൂ';

  @override
  String checkInboxSubtitle(String email) {
    return 'പാസ്‌വേഡ് റീസെറ്റ് ലിങ്ക് അയച്ചിട്ടുണ്ട്\n$email';
  }

  @override
  String get backToSignIn => 'സൈൻ ഇൻ ലേക്ക് മടങ്ങുക';

  @override
  String get whatWouldYouLikeToDo => 'നിങ്ങൾ എന്ത് ചെയ്യാൻ ആഗ്രഹിക്കുന്നു?';

  @override
  String get newMatch => 'പുതിയ മൽസരം';

  @override
  String get newMatchSubtitle =>
      'ടീമുകളെ ക്രമീകരിക്കൂ, ടോസ്സ് ചെയ്യൂ, ലൈവ് സ്കോർ തുടങ്ങൂ';

  @override
  String get matchHistory => 'മൽസര ചരിത്രം';

  @override
  String get matchHistorySubtitle =>
      'കഴിഞ്ഞ മൽസരങ്ങൾ കാണൂ, പന്ത്-പന്ത് സ്കോർകാർഡ് നോക്കൂ';

  @override
  String get liveMatches => 'തത്സമയ മൽസരങ്ങൾ';

  @override
  String get noLiveMatches => 'ഇപ്പോൾ തത്സമയ മൽസരങ്ങൾ ഇല്ല';

  @override
  String get watchLive => 'തത്സമയം കാണുക';

  @override
  String get score => 'സ്കോർ';

  @override
  String get completedMatches => 'കഴിഞ്ഞ മൽസരങ്ങൾ';

  @override
  String get noMatchesYet => 'മൽസരങ്ങൾ ഇല്ല';

  @override
  String get createMatchToStart => 'തുടങ്ങാൻ ഒരു മൽസരം ഉണ്ടാക്കൂ';

  @override
  String get createMatch => 'മൽസരം ഉണ്ടാക്കൂ';

  @override
  String get setupTeamA => 'ടീം A ക്രമീകരിക്കൂ';

  @override
  String get setupTeamB => 'ടീം B ക്രമീകരിക്കൂ';

  @override
  String get teamName => 'ടീം പേര്';

  @override
  String player(int number) {
    return 'കളിക്കാരൻ $number';
  }

  @override
  String get next => 'അടുത്തത് — ടീം B';

  @override
  String get startMatch => 'മൽസരം തുടങ്ങൂ';

  @override
  String get enterTeamName => 'ടീം പേര് നൽകൂ';

  @override
  String get enterPlayerName => 'നിങ്ങളുടെ പേര് നൽകൂ';

  @override
  String get toss => 'ടോസ്സ്';

  @override
  String get tossSubtitle => 'ആരാണ് ആദ്യം എറിയുക എന്ന് തീരുമാനിക്കൂ';

  @override
  String get tossWinner => 'ടോസ്സ് ആര് ജയിച്ചു?';

  @override
  String get shootFirst => 'ആദ്യം എറിയൂ';

  @override
  String get defendFirst => 'ആദ്യം തടയൂ';

  @override
  String get startInnings => 'ഇന്നിംഗ്സ് തുടങ്ങൂ';

  @override
  String innings(int number) {
    return 'ഇന്നിംഗ്സ് $number';
  }

  @override
  String get pointName1 => 'ഒറ്റ';

  @override
  String get pointName2 => 'ഇരട്ട';

  @override
  String get pointName3 => 'മുറുക്ക്';

  @override
  String get pointName4 => 'താളം';

  @override
  String get pointName5 => 'കാവടി';

  @override
  String get pointName6 => 'ഓട്ടം';

  @override
  String get pointName7 => 'പട്ടം';

  @override
  String outsCount(int count, int total) {
    return '$count / $total ഔട്ട്';
  }

  @override
  String get shooting => 'എറിയുന്നു';

  @override
  String get nowShooting => 'ഇപ്പോൾ എറിയുന്നു';

  @override
  String get striker => '⚡ സ്ട്രൈക്കർ';

  @override
  String get pointProgress => 'പോയിന്റ് പുരോഗതി';

  @override
  String get recordThisBall => 'ഈ പന്ത് രേഖപ്പെടുത്തൂ:';

  @override
  String get notDefended => 'തടഞ്ഞില്ല';

  @override
  String get ballGotThrough => 'പന്ത് കടന്നു';

  @override
  String get defended => 'തടഞ്ഞു';

  @override
  String get ballWasBlocked => 'പന്ത് തടഞ്ഞു';

  @override
  String moreNotDefended(int count) {
    return '🔥  $count കൂടി തടയാതിരുന്നാൽ = പോയിന്റ്!';
  }

  @override
  String hintFirstBall(int count) {
    return 'തുടർച്ചയായ $count പന്ത് തടയാതിരുന്നാൽ = 1 പോയിന്റ്';
  }

  @override
  String allPlayers(String team) {
    return 'എല്ലാ കളിക്കാരും — $team';
  }

  @override
  String get liveView => 'തത്സമയ കാഴ്ച';

  @override
  String get out => 'ഔട്ട്';

  @override
  String get matchResult => 'മൽസര ഫലം';

  @override
  String get winner => '🏆 ജേതാവ്';

  @override
  String get teams => 'ടീമുകൾ';

  @override
  String get ballByBall => 'പന്ത്-പന്ത്';

  @override
  String get defended_event => 'തടഞ്ഞു';

  @override
  String get notDefended_event => 'തടഞ്ഞില്ല';

  @override
  String get point => 'പോയിന്റ്';

  @override
  String get matchNotFound => 'മൽസരം കണ്ടെത്തിയില്ല';

  @override
  String error(String message) {
    return 'പിശക്: $message';
  }

  @override
  String get language => 'ഭാഷ';

  @override
  String get english => 'English';

  @override
  String get tamil => 'தமிழ்';

  @override
  String get malayalam => 'മലയാളം';

  @override
  String get createTeam => 'ടീം ഉണ്ടാക്കൂ';

  @override
  String get createTeamSubtitle => '7 കളിക്കാരുടെ ടീം നിർമ്മിക്കൂ';

  @override
  String get myTeams => 'എന്റെ ടീമുകൾ';

  @override
  String get myTeamsSubtitle => 'നിങ്ങളുടെ സംഘങ്ങൾ';

  @override
  String get noTeamsYet => 'ഇതുവരെ ടീം ഇല്ല';

  @override
  String get createFirstTeam => 'ആദ്യ ടീം ഉണ്ടാക്കൂ';

  @override
  String get teamNameLabel => 'ടീം പേര്';

  @override
  String get teamNameHint => 'ഉദാ. ഇടിമിന്നൽ കഴുകൻ';

  @override
  String get selectCaptain => 'ക്യാപ്റ്റനെ തിരഞ്ഞെടുക്കൂ';

  @override
  String get captain => 'ക്യാപ്റ്റൻ';

  @override
  String playerSlot(int number) {
    return 'കളിക്കാരൻ $number';
  }

  @override
  String get searchPlayers => 'രജിസ്റ്റർ ചെയ്ത കളിക്കാരെ തിരയൂ…';

  @override
  String get chooseFromList => 'പട്ടികയിൽ നിന്ന് തിരഞ്ഞെടുക്കൂ';

  @override
  String get orTypeManually => 'അല്ലെങ്കിൽ സ്വന്തം ടൈപ്പ് ചെയ്യൂ';

  @override
  String get registeredUsers => 'രജിസ്റ്റർ ചെയ്ത കളിക്കാർ';

  @override
  String get noUsersFound => 'കളിക്കാർ കണ്ടെത്തിയില്ല';

  @override
  String get teamCreated => 'ടീം ഉണ്ടായി!';

  @override
  String get fillAllPlayers => '7 കളിക്കാരുടെ പേര് നൽകൂ';

  @override
  String get enterTeamNameError => 'ടീം പേര് നൽകൂ';

  @override
  String get deleteTeam => 'ടീം ഇല്ലാക്കൂ';

  @override
  String get confirmDelete => 'ഈ ടീം ഇല്ലാക്കണോ?';

  @override
  String get cancel => 'റദ്ദാക്കൂ';

  @override
  String get delete => 'ഇല്ലാക്കൂ';

  @override
  String get profileSetupTitle => 'നിങ്ങളുടെ പ്രൊഫൈൽ പൂർത്തിയാക്കൂ';

  @override
  String get profileSetupSubtitle => 'നിങ്ങളെക്കുറിച്ച് പറയൂ';

  @override
  String get playerNameLabel => 'കളിക്കാരന്റെ പേര്';

  @override
  String get playerNameHint => 'പൂർണ്ണ നാമം നൽകൂ';

  @override
  String get mobileNumberLabel => 'മൊബൈൽ നമ്പർ';

  @override
  String get mobileNumberHint => '10 അക്ക നമ്പർ നൽകൂ';

  @override
  String get locationLabel => 'സ്ഥലം';

  @override
  String get locationHint => 'നഗരം അല്ലെങ്കിൽ ജില്ല';

  @override
  String get completeSetup => 'കളിക്കാം!';

  @override
  String get profileSaved => 'പ്രൊഫൈൽ സേവ് ചെയ്തു!';

  @override
  String get enterValidMobile => 'ശരിയായ 10 അക്ക നമ്പർ നൽകൂ';

  @override
  String get enterLocation => 'നിങ്ങളുടെ സ്ഥലം നൽകൂ';

  @override
  String get somethingWentWrong => 'എന്തോ തെറ്റ് സംഭവിച്ചു. വീണ്ടും ശ്രമിക്കൂ.';

  @override
  String get incorrectCredentials =>
      'തെറ്റായ ഇമെയിൽ അല്ലെങ്കിൽ പാസ്‌വേഡ്. വീണ്ടും ശ്രമിക്കൂ.';

  @override
  String get emailAlreadyInUse => 'ഈ ഇമെയിൽ ഇതിനകം രജിസ്റ്റർ ചെയ്തിട്ടുണ്ട്.';

  @override
  String get weakPassword =>
      'പാസ്‌വേഡ് ദുർബ്ബലമാണ്. കുറഞ്ഞത് 6 അക്ഷരങ്ങൾ ഉപയോഗിക്കൂ.';

  @override
  String get invalidEmail => 'ശരിയായ ഇമെയിൽ വിലാസം നൽകൂ.';

  @override
  String get tooManyRequests =>
      'ഒരുപാട് ശ്രമങ്ങൾ. കുറച്ച് സമയം കഴിഞ്ഞ് ശ്രമിക്കൂ.';

  @override
  String get noInternet =>
      'ഇന്റർനെറ്റ് കണക്ഷൻ ഇല്ല. നെറ്റ്‌വർക്ക് പരിശോധിക്കൂ.';

  @override
  String get accountDisabled =>
      'ഈ അക്കൗണ്ട് നിർജ്ജീവമാക്കിയിട്ടുണ്ട്. സപ്പോർട്ടിനെ ബന്ധപ്പെടൂ.';

  @override
  String get editProfile => 'പ്രൊഫൈൽ എഡിറ്റ് ചെയ്യുക';

  @override
  String get editProfileSubtitle =>
      'നിങ്ങളുടെ കളിക്കാരന്റെ വിശദാംശങ്ങൾ അപ്‌ഡേറ്റ് ചെയ്യുക';

  @override
  String get saveChanges => 'മാറ്റങ്ങൾ സംരക്ഷിക്കുക';

  @override
  String get undoLastBall => 'പഴയപടിയാക്കുക';

  @override
  String get undoLastBallSublabel => 'കഴിഞ്ഞ പന്ത്';

  @override
  String get nothingToUndo => 'പഴയപടിയാക്കാൻ ഒന്നുമില്ല';

  @override
  String get myStats => 'എന്റെ സ്റ്റാറ്റ്സ്';

  @override
  String get matchesPlayed => 'കളിച്ചത്';

  @override
  String get won => 'ജയിച്ചത്';

  @override
  String get lost => 'തോറ്റത്';

  @override
  String get winRate => 'ജയ%';

  @override
  String get pointsFor => 'പോയിന്റ്';

  @override
  String get pointsAgainst => 'എതിർ പോയിന്റ്';

  @override
  String get noMatchesYet2 => 'ഇനിയും മത്സരങ്ങൾ ഇല്ല';

  @override
  String get teamStats => 'ടീം സ്റ്റാറ്റ്സ്';

  @override
  String get editTeam => 'ടീം തിരുത്തുക';

  @override
  String get saveTeam => 'ടീം സേവ് ചെയ്യുക';

  @override
  String get playerProfile => 'കളിക്കാർ പ്രൊഫൈൽ';

  @override
  String get tapToSetCaptain => 'ക്യാപ്റ്റനെ സജ്ജമാക്കാൻ ടാപ്പ് ചെയ്യുക';

  @override
  String get editMode => 'എഡിറ്റ് മോഡ്';

  @override
  String get pauseMatch => 'മത്സരം നിർത്തുക';

  @override
  String get resumeMatch => 'മത്സരം തുടരുക';

  @override
  String get matchPaused => 'മത്സരം നിർത്തിവെച്ചിരിക്കുന്നു';

  @override
  String targetBanner(int count) {
    return 'ജയിക്കാൻ $count കൂടി വേണം';
  }

  @override
  String chasingTeam(String team) {
    return 'ചേസ് ചെയ്യുന്നത്: $team';
  }

  @override
  String watchCount(int count) {
    return '$count പേർ കാണുന്നു';
  }

  @override
  String get leaderboard => 'ലീഡർബോർഡ്';

  @override
  String get leaderboardSubtitle => 'മികച്ച കളിക്കാർ';

  @override
  String get mostWins => 'കൂടുതൽ ജയം';

  @override
  String get mostPlayed => 'കൂടുതൽ കളിച്ചത്';

  @override
  String get noLeaderboardData => 'ഡേറ്റ ഇല്ല';

  @override
  String get shareScorecard => 'സ്കോർകാർഡ് പങ്കിടുക';

  @override
  String get sharingScorecard => 'പങ്കിടുന്നു...';

  @override
  String get headToHead => 'നേർക്കുനേർ';

  @override
  String headToHeadVs(String a, String b) {
    return '$a vs $b';
  }

  @override
  String get noH2HData => 'നേർക്കുനേർ ഡേറ്റ ഇല്ല';

  @override
  String get tournaments => 'ടൂർണമെന്റുകൾ';

  @override
  String get tournamentSubtitle => 'മത്സരങ്ങൾ സംഘടിപ്പിക്കുക';

  @override
  String get openTournaments => 'തുറന്ന';

  @override
  String get activeTournaments => 'സജീവം';

  @override
  String get completedTournaments => 'പൂർത്തിയായ';

  @override
  String get createTournament => 'ടൂർണമെന്റ് ഉണ്ടാക്കുക';

  @override
  String get joinTournament => 'ടൂർണമെന്റ് ചേരുക';

  @override
  String get tournamentFormat => 'ഫോർമാറ്റ്';

  @override
  String get knockout => 'നോക്കൗട്ട്';

  @override
  String get roundRobin => 'റൗണ്ട് റോബിൻ';

  @override
  String get startTournament => 'ടൂർണമെന്റ് ആരംഭിക്കുക';

  @override
  String teamsCount(int count) {
    return '$count ടീമുകൾ';
  }

  @override
  String get standings => 'സ്റ്റാൻഡിംഗ്സ്';

  @override
  String get played => 'കളി';

  @override
  String get points => 'പോയിന്റ്';

  @override
  String get watchAdUnlock => 'ചെറിയ പരസ്യം കണ്ട് അൺലോക്ക് ചെയ്യൂ';

  @override
  String get removeAdsHour => '1 മണിക്കൂർ പരസ്യങ്ങൾ ഒഴിവാക്കൂ';

  @override
  String adFreeActive(int minutes) {
    return 'ഇനി $minutes മിനിറ്റ് പരസ്യമില്ല';
  }

  @override
  String get detailedStats => 'വിശദമായ സ്റ്റാറ്റ്സ്';

  @override
  String get avgPointsPerMatch => 'മത്സരത്തിന് ശരാശരി പോയിന്റ്';

  @override
  String get pointDifference => 'പോയിന്റ് വ്യത്യാസം';

  @override
  String get teamLimitTitle => 'ടീം പരിധി എത്തി';

  @override
  String teamLimitBody(int count) {
    return '$count ടീമുകൾ സൗജന്യമായി സൂക്ഷിക്കാം. 24 മണിക്കൂർ കൂടുതൽ ടീമുകൾ ഉണ്ടാക്കാൻ ചെറിയ പരസ്യം കാണൂ.';
  }

  @override
  String get adNotAvailable =>
      'ഇപ്പോൾ പരസ്യം ലഭ്യമല്ല. അല്പസമയം കഴിഞ്ഞ് ശ്രമിക്കൂ.';

  @override
  String get unlockedThanks => 'അൺലോക്ക് ചെയ്തു. പിന്തുണയ്ക്ക് നന്ദി!';

  @override
  String get tournamentLimitTitle => 'ടൂർണമെന്റ് പരിധി എത്തി';

  @override
  String tournamentLimitBody(int count) {
    return '$count ടൂർണമെന്റുകൾ സൗജന്യമായി ഉണ്ടാക്കാം. 24 മണിക്കൂർ കൂടുതൽ ഉണ്ടാക്കാൻ ചെറിയ പരസ്യം കാണൂ.';
  }

  @override
  String get periodAllTime => 'എല്ലാ കാലവും';

  @override
  String get periodThisMonth => 'ഈ മാസം';

  @override
  String get periodThisWeek => 'ഈ ആഴ്ച';

  @override
  String get exportCsv => 'CSV ആയി എക്സ്പോർട്ട്';

  @override
  String get sudokuTitle => 'സുഡോകു കളിക്കൂ';

  @override
  String get sudokuSubtitle => '1 സൗജന്യ സൂചന · 3 ജീവൻ · കൂടുതലിന് പരസ്യം കാണൂ';

  @override
  String get sudokuHintFree => 'സൗജന്യ സൂചന';

  @override
  String get sudokuHintAd => 'സൂചന · പരസ്യം കാണൂ';

  @override
  String get sudokuNewGame => 'പുതിയ ഗെയിം';

  @override
  String get sudokuEasy => 'എളുപ്പം';

  @override
  String get sudokuMedium => 'ഇടത്തരം';

  @override
  String get sudokuHard => 'കഠിനം';

  @override
  String get sudokuExtraHard => 'അതികഠിനം';

  @override
  String get sudokuExpert => 'വിദഗ്ധൻ';

  @override
  String get sudokuExtreme => 'അതിതീവ്രം';

  @override
  String get walletTitle => 'നാണയങ്ങൾ';

  @override
  String get dailyCheckin => 'ദിവസേനയുള്ള ചെക്ക്-ഇൻ';

  @override
  String claimCoins(int n) {
    return '+$n നാണയം നേടുക';
  }

  @override
  String claimDouble(int n) {
    return '×2 നേടുക (+$n) · പരസ്യം കാണുക';
  }

  @override
  String get claimedToday => 'നേടി · നാളെ വരൂ';

  @override
  String get moreCoins => 'കൂടുതൽ നാണയങ്ങൾ നേടുക';

  @override
  String watchForCoins(int n) {
    return 'പരസ്യം കാണുക · +$n നാണയം';
  }

  @override
  String adsLeftToday(int n) {
    return 'ഇന്ന് $n ബാക്കി';
  }

  @override
  String get coinsEarnHint =>
      'ദിവസേനയുള്ള ചെക്ക്-ഇൻ, സുഡോകു, ഓപ്ഷണൽ പരസ്യങ്ങൾ എന്നിവയിലൂടെ നാണയം നേടുക. പരസ്യമില്ലാതെ സൗകര്യങ്ങൾ തുറക്കാൻ ചെലവഴിക്കുക.';

  @override
  String coinsEarned(int n) {
    return '+$n നാണയം';
  }

  @override
  String get unlockChooseTitle => 'ഇത് തുറക്കുക';

  @override
  String unlockChooseBody(int n) {
    return 'ചെറിയ പരസ്യം കാണുക അല്ലെങ്കിൽ നാണയം ചെലവഴിക്കുക (നിങ്ങളുടെ പക്കൽ $n).';
  }

  @override
  String unlockNotEnoughCoins(int cost, int balance) {
    return 'ചെറിയ പരസ്യം കാണുക അല്ലെങ്കിൽ നാണയം നേടുക: ആവശ്യം $cost, ഉള്ളത് $balance.';
  }

  @override
  String spendCoins(int n) {
    return '$n നാണയം';
  }

  @override
  String get watchAd => 'പരസ്യം കാണുക';

  @override
  String get sudokuDaily => 'ദിവസേന';

  @override
  String get sudokuDailyDone => 'ദിവസേന കഴിഞ്ഞു';

  @override
  String sudokuStreak(int n) {
    return 'തുടർച്ച: $n';
  }

  @override
  String sudokuStash(int h, int l) {
    return 'സേവ്: $h സൂചന, $l ജീവൻ';
  }

  @override
  String get sudokuBonus => 'ബോണസ് · പരസ്യം കാണുക';

  @override
  String sudokuDailySolvedBody(int n) {
    return 'ദിവസേനയുള്ള ചലഞ്ച് പൂർത്തിയായി! തുടർച്ച: $n. 2 സൂചനയും 1 ജീവനും സേവ് ചെയ്യാൻ പരസ്യം കാണുക.';
  }

  @override
  String sudokuHintSaved(int n) {
    return 'സേവ് ചെയ്ത സൂചന ($n)';
  }

  @override
  String get sponsorPresented => 'അവതരിപ്പിക്കുന്നത്';

  @override
  String get themeColors => 'ആപ്പ് നിറങ്ങൾ';

  @override
  String get themeColorsBody =>
      'ഹെഡറിന് ഏതെങ്കിലും രണ്ട് നിറങ്ങൾ തിരഞ്ഞെടുത്ത് സൗജന്യമായി കാണുക; പ്രയോഗിക്കാൻ ചെറിയ പരസ്യം കാണുക. ഓരോ നിറം മാറ്റത്തിനും പരസ്യം ആവശ്യമാണ്.';

  @override
  String get themeColorsUnlock => 'നിറങ്ങൾ പ്രയോഗിക്കാൻ പരസ്യം കാണുക';

  @override
  String get themeColorFirst => 'നിറം 1 (ഇരുണ്ടത്)';

  @override
  String get themeColorSecond => 'നിറം 2 (തെളിച്ചം)';

  @override
  String get themePresets => 'പ്രീസെറ്റുകൾ';

  @override
  String get themeApply => 'പ്രയോഗിക്കുക';

  @override
  String get themeReset => 'പച്ചയിലേക്ക് മടങ്ങുക';

  @override
  String get sudokuGameOverTitle => 'ജീവൻ തീർന്നു';

  @override
  String get sudokuGameOverBody =>
      'ഒരു അധിക ജീവൻ നേടി തുടരാൻ ചെറിയ പരസ്യം കാണൂ, അല്ലെങ്കിൽ പുതിയ ഗെയിം തുടങ്ങൂ.';

  @override
  String get sudokuExtraLife => 'അധിക ജീവൻ · പരസ്യം കാണൂ';

  @override
  String get sudokuSolvedTitle => 'പരിഹരിച്ചു!';

  @override
  String get sudokuSolvedBody => 'കൊള്ളാം! നിങ്ങൾ പസിൽ പരിഹരിച്ചു.';

  @override
  String get sudokuErase => 'മായ്ക്കൂ';

  @override
  String get sudokuLives => 'ജീവൻ';

  @override
  String get sudokuPickCell => 'ആദ്യം ഒരു കള്ളി തൊടൂ';
}
