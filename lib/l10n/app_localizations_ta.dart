// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Tamil (`ta`).
class AppLocalizationsTa extends AppLocalizations {
  AppLocalizationsTa([String locale = 'ta']) : super(locale);

  @override
  String get appName => 'ஓணப்பந்து';

  @override
  String get appTagline => '7 பேர் கொண்ட பந்து விளையாட்டு மதிப்பெண் பலகை';

  @override
  String get signIn => 'உள்நுழைய';

  @override
  String get signInSubtitle =>
      'ஆட்டங்களை பதிவு செய்யவும் நேரலையிலும் பார்க்கவும்';

  @override
  String get signInButton => 'உள்நுழைய';

  @override
  String get emailAddress => 'மின்னஞ்சல் முகவரி';

  @override
  String get password => 'கடவுச்சொல்';

  @override
  String get forgotPassword => 'கடவுச்சொல் மறந்துவிட்டதா?';

  @override
  String get dontHaveAccount => 'கணக்கு இல்லையா?';

  @override
  String get createOne => 'உருவாக்குங்கள்';

  @override
  String get enterEmail => 'மின்னஞ்சலை உள்ளிடவும்';

  @override
  String get enterPassword => 'கடவுச்சொல்லை உள்ளிடவும்';

  @override
  String get register => 'கணக்கை உருவாக்கு';

  @override
  String get registerSubtitle => 'இணைந்து ஆட்டங்களை பதிவு செய்யுங்கள்';

  @override
  String get registerButton => 'கணக்கை உருவாக்கு';

  @override
  String get fullName => 'முழு பெயர்';

  @override
  String get confirmPassword => 'கடவுச்சொல்லை உறுதிப்படுத்தவும்';

  @override
  String get alreadyHaveAccount => 'ஏற்கனவே கணக்கு உள்ளதா?';

  @override
  String get enterName => 'பெயரை உள்ளிடவும்';

  @override
  String get passwordsDoNotMatch => 'கடவுச்சொற்கள் பொருந்தவில்லை';

  @override
  String get resetPassword => 'கடவுச்சொல்லை மீட்டமை';

  @override
  String get resetPasswordSubtitle =>
      'மின்னஞ்சலை உள்ளிடவும், மீட்டமைப்பு இணைப்பை அனுப்புவோம்';

  @override
  String get sendResetLink => 'மீட்டமைப்பு இணைப்பை அனுப்பு';

  @override
  String get rememberPassword => 'கடவுச்சொல் நினைவிருக்கிறதா?';

  @override
  String get checkInbox => 'உங்கள் அஞ்சல் பெட்டியை பாருங்கள்';

  @override
  String checkInboxSubtitle(String email) {
    return 'கடவுச்சொல் மீட்டமைப்பு இணைப்பு அனுப்பப்பட்டது\n$email';
  }

  @override
  String get backToSignIn => 'உள்நுழைவுக்கு திரும்பு';

  @override
  String get whatWouldYouLikeToDo => 'நீங்கள் என்ன செய்ய விரும்புகிறீர்கள்?';

  @override
  String get newMatch => 'புதிய போட்டி';

  @override
  String get newMatchSubtitle =>
      'அணிகளை அமை, நாணயம் சாய்த்து, நேரலை மதிப்பெண்ணை தொடங்கு';

  @override
  String get matchHistory => 'போட்டி வரலாறு';

  @override
  String get matchHistorySubtitle =>
      'முடிந்த போட்டிகளை பாருங்கள் மற்றும் பந்து-பந்தாக பதிவுகளை பாருங்கள்';

  @override
  String get liveMatches => 'நேரலை போட்டிகள்';

  @override
  String get noLiveMatches => 'இப்போது நேரலை போட்டிகள் இல்லை';

  @override
  String get watchLive => 'நேரலை பார்க்க';

  @override
  String get score => 'மதிப்பெண்';

  @override
  String get completedMatches => 'முடிந்த போட்டிகள்';

  @override
  String get noMatchesYet => 'போட்டிகள் இல்லை';

  @override
  String get createMatchToStart => 'தொடங்க ஒரு போட்டியை உருவாக்குங்கள்';

  @override
  String get createMatch => 'போட்டியை உருவாக்கு';

  @override
  String get setupTeamA => 'அணி A அமை';

  @override
  String get setupTeamB => 'அணி B அமை';

  @override
  String get teamName => 'அணியின் பெயர்';

  @override
  String player(int number) {
    return 'வீரர் $number';
  }

  @override
  String get next => 'அடுத்தது — அணி B';

  @override
  String get startMatch => 'போட்டி தொடங்கு';

  @override
  String get enterTeamName => 'அணியின் பெயரை உள்ளிடவும்';

  @override
  String get enterPlayerName => 'உங்கள் பெயரை உள்ளிடவும்';

  @override
  String get toss => 'நாணயம் சாய்த்தல்';

  @override
  String get tossSubtitle => 'யார் முதலில் எறிவது என்று முடிவு செய்யுங்கள்';

  @override
  String get tossWinner => 'நாணயம் சாய்த்தலில் யார் வென்றனர்?';

  @override
  String get shootFirst => 'முதலில் எறி';

  @override
  String get defendFirst => 'முதலில் தடு';

  @override
  String get startInnings => 'இன்னிங்ஸ் தொடங்கு';

  @override
  String innings(int number) {
    return 'இன்னிங்ஸ் $number';
  }

  @override
  String get pointName1 => 'ஒற்றை';

  @override
  String get pointName2 => 'இரட்டை';

  @override
  String get pointName3 => 'முறுக்கி';

  @override
  String get pointName4 => 'தாளம்';

  @override
  String get pointName5 => 'காவடி';

  @override
  String get pointName6 => 'ஓட்டம்';

  @override
  String get pointName7 => 'பட்டம்';

  @override
  String outsCount(int count, int total) {
    return '$count / $total அவுட்';
  }

  @override
  String get shooting => 'எறிகிறது';

  @override
  String get nowShooting => 'இப்போது எறிகிறது';

  @override
  String get striker => '⚡ ஸ்ட்ரைக்கர்';

  @override
  String get pointProgress => 'புள்ளி முன்னேற்றம்';

  @override
  String get recordThisBall => 'இந்த பந்தை பதிவு செய்:';

  @override
  String get notDefended => 'தடுக்கப்படவில்லை';

  @override
  String get ballGotThrough => 'பந்து கடந்தது';

  @override
  String get defended => 'தடுக்கப்பட்டது';

  @override
  String get ballWasBlocked => 'பந்து தடுக்கப்பட்டது';

  @override
  String moreNotDefended(int count) {
    return '🔥  $count மேலும் தடுக்கப்படவில்லை = புள்ளி!';
  }

  @override
  String hintFirstBall(int count) {
    return 'தொடர்ச்சியாக $count தடுக்கப்படாத பந்துகள் = 1 புள்ளி';
  }

  @override
  String allPlayers(String team) {
    return 'அனைத்து வீரர்களும் — $team';
  }

  @override
  String get liveView => 'நேரலை காட்சி';

  @override
  String get out => 'அவுட்';

  @override
  String get matchResult => 'போட்டி முடிவு';

  @override
  String get winner => '🏆 வெற்றியாளர்';

  @override
  String get teams => 'அணிகள்';

  @override
  String get ballByBall => 'பந்து-பந்தாக';

  @override
  String get defended_event => 'தடுக்கப்பட்டது';

  @override
  String get notDefended_event => 'தடுக்கப்படவில்லை';

  @override
  String get point => 'புள்ளி';

  @override
  String get matchNotFound => 'போட்டி கிடைக்கவில்லை';

  @override
  String error(String message) {
    return 'பிழை: $message';
  }

  @override
  String get language => 'மொழி';

  @override
  String get english => 'English';

  @override
  String get tamil => 'தமிழ்';

  @override
  String get malayalam => 'മലയാളം';

  @override
  String get createTeam => 'அணி உருவாக்கு';

  @override
  String get createTeamSubtitle => '7 பேர் கொண்ட அணியை அமைக்கவும்';

  @override
  String get myTeams => 'என் அணிகள்';

  @override
  String get myTeamsSubtitle => 'உங்கள் சேமித்த அணிகள்';

  @override
  String get noTeamsYet => 'இன்னும் அணி இல்லை';

  @override
  String get createFirstTeam => 'முதல் அணியை உருவாக்கவும்';

  @override
  String get teamNameLabel => 'அணியின் பெயர்';

  @override
  String get teamNameHint => 'எ.கா. இடி கழுகுகள்';

  @override
  String get selectCaptain => 'கேப்டனை தேர்ந்தெடுக்கவும்';

  @override
  String get captain => 'கேப்டன்';

  @override
  String playerSlot(int number) {
    return 'வீரர் $number';
  }

  @override
  String get searchPlayers => 'பதிவு செய்யப்பட்ட வீரர்களை தேடுங்கள்…';

  @override
  String get chooseFromList => 'பட்டியலிலிருந்து தேர்வு செய்யவும்';

  @override
  String get orTypeManually => 'அல்லது கைமுறையாக தட்டச்சு செய்யவும்';

  @override
  String get registeredUsers => 'பதிவு செய்யப்பட்ட வீரர்கள்';

  @override
  String get noUsersFound => 'வீரர்கள் யாரும் இல்லை';

  @override
  String get teamCreated => 'அணி உருவாக்கப்பட்டது!';

  @override
  String get fillAllPlayers => '7 வீரர் பெயர்களையும் நிரப்பவும்';

  @override
  String get enterTeamNameError => 'அணியின் பெயரை உள்ளிடவும்';

  @override
  String get deleteTeam => 'அணியை நீக்கு';

  @override
  String get confirmDelete => 'இந்த அணியை நீக்கவா?';

  @override
  String get cancel => 'ரத்து செய்';

  @override
  String get delete => 'நீக்கு';

  @override
  String get profileSetupTitle => 'உங்கள் சுயவிவரத்தை நிறைவு செய்யுங்கள்';

  @override
  String get profileSetupSubtitle => 'உங்களைப் பற்றி சொல்லுங்கள்';

  @override
  String get playerNameLabel => 'வீரர் பெயர்';

  @override
  String get playerNameHint => 'உங்கள் முழு பெயரை உள்ளிடவும்';

  @override
  String get mobileNumberLabel => 'மொபைல் எண்';

  @override
  String get mobileNumberHint => '10 இலக்க எண்ணை உள்ளிடவும்';

  @override
  String get locationLabel => 'இருப்பிடம்';

  @override
  String get locationHint => 'நகரம் அல்லது மாவட்டம்';

  @override
  String get completeSetup => 'விளையாடலாம்!';

  @override
  String get profileSaved => 'சுயவிவரம் சேமிக்கப்பட்டது!';

  @override
  String get enterValidMobile => 'சரியான 10 இலக்க எண்ணை உள்ளிடவும்';

  @override
  String get enterLocation => 'உங்கள் இருப்பிடத்தை உள்ளிடவும்';

  @override
  String get somethingWentWrong => 'ஏதோ தவறு நடந்தது. மீண்டும் முயற்சிக்கவும்.';

  @override
  String get incorrectCredentials =>
      'தவறான மின்னஞ்சல் அல்லது கடவுச்சொல். மீண்டும் முயற்சிக்கவும்.';

  @override
  String get emailAlreadyInUse =>
      'இந்த மின்னஞ்சல் ஏற்கனவே பதிவு செய்யப்பட்டுள்ளது.';

  @override
  String get weakPassword =>
      'கடவுச்சொல் மிகவும் எளிது. குறைந்தது 6 எழுத்துகள் பயன்படுத்தவும்.';

  @override
  String get invalidEmail => 'சரியான மின்னஞ்சல் முகவரியை உள்ளிடவும்.';

  @override
  String get tooManyRequests =>
      'மிகவும் அதிக முயற்சிகள். சிறிது நேரம் பிறகு முயற்சிக்கவும்.';

  @override
  String get noInternet =>
      'இணைய இணைப்பு இல்லை. உங்கள் நெட்வொர்க்கை சரிபார்க்கவும்.';

  @override
  String get accountDisabled =>
      'இந்த கணக்கு முடக்கப்பட்டுள்ளது. ஆதரவை தொடர்பு கொள்ளவும்.';

  @override
  String get editProfile => 'சுயவிவரத்தை திருத்து';

  @override
  String get editProfileSubtitle =>
      'உங்கள் விளையாட்டு விவரங்களை புதுப்பிக்கவும்';

  @override
  String get saveChanges => 'மாற்றங்களை சேமி';

  @override
  String get undoLastBall => 'செயல்தவிர்';

  @override
  String get undoLastBallSublabel => 'கடந்த பந்து';

  @override
  String get nothingToUndo => 'செயல்தவிர்க்க ஏதுமில்லை';

  @override
  String get myStats => 'என் புள்ளிவிவரம்';

  @override
  String get matchesPlayed => 'ஆடியவை';

  @override
  String get won => 'வென்றவை';

  @override
  String get lost => 'தோற்றவை';

  @override
  String get winRate => 'வெற்றி%';

  @override
  String get pointsFor => 'புள்ளிகள்';

  @override
  String get pointsAgainst => 'எதிர் புள்ளிகள்';

  @override
  String get noMatchesYet2 => 'இன்னும் போட்டிகள் இல்லை';

  @override
  String get teamStats => 'அணி புள்ளிவிவரம்';

  @override
  String get editTeam => 'அணியை திருத்து';

  @override
  String get saveTeam => 'அணியை சேமி';

  @override
  String get playerProfile => 'வீரர் சுயவிவரம்';

  @override
  String get tapToSetCaptain => 'கேப்டனை அமைக்க தட்டவும்';

  @override
  String get editMode => 'திருத்தும் முறை';

  @override
  String get pauseMatch => 'போட்டியை இடைநிறுத்து';

  @override
  String get resumeMatch => 'போட்டியை தொடர்';

  @override
  String get matchPaused => 'போட்டி இடைநிறுத்தப்பட்டது';

  @override
  String targetBanner(int count) {
    return 'வெற்றிக்கு $count மேலும் தேவை';
  }

  @override
  String chasingTeam(String team) {
    return 'துரத்துகிறது: $team';
  }

  @override
  String watchCount(int count) {
    return '$count பேர் பார்க்கிறார்கள்';
  }

  @override
  String get leaderboard => 'லீடர்போர்டு';

  @override
  String get leaderboardSubtitle => 'சிறந்த வீரர்கள்';

  @override
  String get mostWins => 'அதிக வெற்றிகள்';

  @override
  String get mostPlayed => 'அதிக போட்டிகள்';

  @override
  String get noLeaderboardData => 'தரவு இல்லை';

  @override
  String get shareScorecard => 'ஸ்கோர்கார்டை பகிர்';

  @override
  String get sharingScorecard => 'பகிர்கிறது...';

  @override
  String get headToHead => 'நேர் மோதல்';

  @override
  String headToHeadVs(String a, String b) {
    return '$a vs $b';
  }

  @override
  String get noH2HData => 'நேர் மோதல் தரவு இல்லை';

  @override
  String get tournaments => 'போட்டிகள்';

  @override
  String get tournamentSubtitle => 'போட்டிகளை ஒழுங்கமை';

  @override
  String get openTournaments => 'திறந்த';

  @override
  String get activeTournaments => 'செயலில்';

  @override
  String get completedTournaments => 'முடிந்தவை';

  @override
  String get createTournament => 'போட்டி உருவாக்கு';

  @override
  String get joinTournament => 'போட்டியில் சேர்';

  @override
  String get tournamentFormat => 'வடிவம்';

  @override
  String get knockout => 'நாக்அவுட்';

  @override
  String get roundRobin => 'ரவுண்ட் ராபின்';

  @override
  String get startTournament => 'போட்டி தொடங்கு';

  @override
  String teamsCount(int count) {
    return '$count அணிகள்';
  }

  @override
  String get standings => 'நிலைகள்';

  @override
  String get played => 'ஆ';

  @override
  String get points => 'புள்';

  @override
  String get watchAdUnlock => 'சிறிய விளம்பரத்தைப் பார்த்து திறக்கவும்';

  @override
  String get removeAdsHour => '1 மணி நேரம் விளம்பரங்களை நீக்கு';

  @override
  String adFreeActive(int minutes) {
    return 'இன்னும் $minutes நிமிடம் விளம்பரமில்லை';
  }

  @override
  String get detailedStats => 'விரிவான புள்ளிவிவரம்';

  @override
  String get avgPointsPerMatch => 'போட்டிக்கு சராசரி புள்ளிகள்';

  @override
  String get pointDifference => 'புள்ளி வித்தியாசம்';

  @override
  String get teamLimitTitle => 'அணி வரம்பு எட்டப்பட்டது';

  @override
  String teamLimitBody(int count) {
    return '$count அணிகளை இலவசமாக வைத்திருக்கலாம். 24 மணி நேரம் கூடுதல் அணிகளை உருவாக்க சிறிய விளம்பரத்தைப் பாருங்கள்.';
  }

  @override
  String get adNotAvailable =>
      'இப்போது விளம்பரம் இல்லை. சிறிது நேரம் கழித்து முயற்சிக்கவும்.';

  @override
  String get unlockedThanks => 'திறக்கப்பட்டது. ஆதரவுக்கு நன்றி!';

  @override
  String get tournamentLimitTitle => 'போட்டித்தொடர் வரம்பு எட்டப்பட்டது';

  @override
  String tournamentLimitBody(int count) {
    return '$count போட்டித்தொடர்களை இலவசமாக உருவாக்கலாம். 24 மணி நேரம் கூடுதலாக உருவாக்க சிறிய விளம்பரத்தைப் பாருங்கள்.';
  }

  @override
  String get periodAllTime => 'எல்லா காலமும்';

  @override
  String get periodThisMonth => 'இந்த மாதம்';

  @override
  String get periodThisWeek => 'இந்த வாரம்';

  @override
  String get exportCsv => 'CSV ஆக ஏற்றுமதி';

  @override
  String get sudokuTitle => 'சுடோகு விளையாடு';

  @override
  String get sudokuSubtitle =>
      '1 இலவச குறிப்பு · 3 உயிர்கள் · மேலும் பெற விளம்பரம் பாருங்கள்';

  @override
  String get sudokuHintFree => 'இலவச குறிப்பு';

  @override
  String get sudokuHintAd => 'குறிப்பு · விளம்பரம் பார்';

  @override
  String get sudokuNewGame => 'புதிய ஆட்டம்';

  @override
  String get sudokuEasy => 'எளிது';

  @override
  String get sudokuMedium => 'நடுத்தரம்';

  @override
  String get sudokuHard => 'கடினம்';

  @override
  String get sudokuExtraHard => 'மிகக் கடினம்';

  @override
  String get sudokuExpert => 'நிபுணர்';

  @override
  String get sudokuExtreme => 'தீவிரம்';

  @override
  String get walletTitle => 'நாணயங்கள்';

  @override
  String get dailyCheckin => 'தினசரி வருகை';

  @override
  String claimCoins(int n) {
    return '+$n நாணயம் பெறு';
  }

  @override
  String claimDouble(int n) {
    return '×2 பெறு (+$n) · விளம்பரம் பார்';
  }

  @override
  String get claimedToday => 'பெற்றாயிற்று · நாளை வாருங்கள்';

  @override
  String get moreCoins => 'மேலும் நாணயங்கள் சம்பாதிக்க';

  @override
  String watchForCoins(int n) {
    return 'விளம்பரம் பார் · +$n நாணயம்';
  }

  @override
  String adsLeftToday(int n) {
    return 'இன்று $n மீதம்';
  }

  @override
  String get coinsEarnHint =>
      'தினசரி வருகை, சுடோகு, விருப்ப விளம்பரங்கள் மூலம் நாணயம் பெறுங்கள். விளம்பரமின்றி வசதிகளைத் திறக்க செலவிடுங்கள்.';

  @override
  String coinsEarned(int n) {
    return '+$n நாணயம்';
  }

  @override
  String get unlockChooseTitle => 'இதைத் திற';

  @override
  String unlockChooseBody(int n) {
    return 'சிறு விளம்பரம் பாருங்கள் அல்லது நாணயம் செலவிடுங்கள் (உங்களிடம் $n).';
  }

  @override
  String unlockNotEnoughCoins(int cost, int balance) {
    return 'சிறு விளம்பரம் பாருங்கள் அல்லது நாணயம் சேருங்கள்: தேவை $cost, உங்களிடம் $balance.';
  }

  @override
  String spendCoins(int n) {
    return '$n நாணயம்';
  }

  @override
  String get watchAd => 'விளம்பரம் பார்';

  @override
  String get sudokuDaily => 'தினசரி';

  @override
  String get sudokuDailyDone => 'தினசரி முடிந்தது';

  @override
  String sudokuStreak(int n) {
    return 'தொடர்: $n';
  }

  @override
  String sudokuStash(int h, int l) {
    return 'சேமிப்பு: $h குறிப்பு, $l உயிர்';
  }

  @override
  String get sudokuBonus => 'போனஸ் · விளம்பரம் பார்';

  @override
  String sudokuDailySolvedBody(int n) {
    return 'தினசரி சவால் முடிந்தது! தொடர்: $n. 2 குறிப்பு, 1 உயிரை சேமிக்க விளம்பரம் பாருங்கள்.';
  }

  @override
  String sudokuHintSaved(int n) {
    return 'சேமித்த குறிப்பு ($n)';
  }

  @override
  String get sponsorPresented => 'வழங்குபவர்';

  @override
  String get themeColors => 'ஆப் நிறங்கள்';

  @override
  String get themeColorsBody =>
      'தலைப்பு நிறத்திற்கு எந்த இரண்டு நிறங்களையும் தேர்ந்தெடுத்து இலவசமாகப் பாருங்கள்; பயன்படுத்த சிறு விளம்பரம் பாருங்கள். ஒவ்வொரு நிற மாற்றத்திற்கும் விளம்பரம் தேவை.';

  @override
  String get themeColorsUnlock => 'நிறங்களைப் பயன்படுத்த விளம்பரம் பார்';

  @override
  String get themeColorFirst => 'நிறம் 1 (அடர்)';

  @override
  String get themeColorSecond => 'நிறம் 2 (பிரகாசம்)';

  @override
  String get themePresets => 'முன்னமைவுகள்';

  @override
  String get themeApply => 'பயன்படுத்து';

  @override
  String get themeReset => 'பச்சைக்கு மீட்டமை';

  @override
  String get sudokuGameOverTitle => 'உயிர்கள் தீர்ந்துவிட்டன';

  @override
  String get sudokuGameOverBody =>
      'கூடுதல் உயிர் பெற்று தொடர சிறிய விளம்பரத்தைப் பாருங்கள், அல்லது புதிய ஆட்டம் தொடங்குங்கள்.';

  @override
  String get sudokuExtraLife => 'கூடுதல் உயிர் · விளம்பரம் பார்';

  @override
  String get sudokuSolvedTitle => 'தீர்த்துவிட்டீர்கள்!';

  @override
  String get sudokuSolvedBody => 'அருமை! புதிரை தீர்த்துவிட்டீர்கள்.';

  @override
  String get sudokuErase => 'அழி';

  @override
  String get sudokuLives => 'உயிர்கள்';

  @override
  String get sudokuPickCell => 'முதலில் ஒரு கட்டத்தைத் தொடுங்கள்';
}
