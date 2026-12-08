import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ml.dart';
import 'app_localizations_ta.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ml'),
    Locale('ta'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'ஓணப்பந்து'**
  String get appName;

  /// No description provided for @appTagline.
  ///
  /// In en, this message translates to:
  /// **'7-a-side ball game scorer'**
  String get appTagline;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @signInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to score and stream matches'**
  String get signInSubtitle;

  /// No description provided for @signInButton.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInButton;

  /// No description provided for @emailAddress.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get emailAddress;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @dontHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get dontHaveAccount;

  /// No description provided for @createOne.
  ///
  /// In en, this message translates to:
  /// **'Create one'**
  String get createOne;

  /// No description provided for @enterEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter your email'**
  String get enterEmail;

  /// No description provided for @enterPassword.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get enterPassword;

  /// No description provided for @register.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get register;

  /// No description provided for @registerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Join and start scoring matches'**
  String get registerSubtitle;

  /// No description provided for @registerButton.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get registerButton;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullName;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPassword;

  /// No description provided for @alreadyHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get alreadyHaveAccount;

  /// No description provided for @enterName.
  ///
  /// In en, this message translates to:
  /// **'Enter your name'**
  String get enterName;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get passwordsDoNotMatch;

  /// No description provided for @resetPassword.
  ///
  /// In en, this message translates to:
  /// **'Reset Password'**
  String get resetPassword;

  /// No description provided for @resetPasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your email and we\'ll send a reset link'**
  String get resetPasswordSubtitle;

  /// No description provided for @sendResetLink.
  ///
  /// In en, this message translates to:
  /// **'Send Reset Link'**
  String get sendResetLink;

  /// No description provided for @rememberPassword.
  ///
  /// In en, this message translates to:
  /// **'Remember your password?'**
  String get rememberPassword;

  /// No description provided for @checkInbox.
  ///
  /// In en, this message translates to:
  /// **'Check your inbox'**
  String get checkInbox;

  /// No description provided for @checkInboxSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A password reset link has been sent to\n{email}'**
  String checkInboxSubtitle(String email);

  /// No description provided for @backToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Back to Sign In'**
  String get backToSignIn;

  /// No description provided for @whatWouldYouLikeToDo.
  ///
  /// In en, this message translates to:
  /// **'What would you like to do?'**
  String get whatWouldYouLikeToDo;

  /// No description provided for @newMatch.
  ///
  /// In en, this message translates to:
  /// **'New Match'**
  String get newMatch;

  /// No description provided for @newMatchSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Set up teams, do the toss, and start scoring a live match'**
  String get newMatchSubtitle;

  /// No description provided for @matchHistory.
  ///
  /// In en, this message translates to:
  /// **'Match History'**
  String get matchHistory;

  /// No description provided for @matchHistorySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Browse completed matches and view ball-by-ball scorecards'**
  String get matchHistorySubtitle;

  /// No description provided for @liveMatches.
  ///
  /// In en, this message translates to:
  /// **'Live Matches'**
  String get liveMatches;

  /// No description provided for @noLiveMatches.
  ///
  /// In en, this message translates to:
  /// **'No live matches right now'**
  String get noLiveMatches;

  /// No description provided for @watchLive.
  ///
  /// In en, this message translates to:
  /// **'Watch Live'**
  String get watchLive;

  /// No description provided for @score.
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get score;

  /// No description provided for @completedMatches.
  ///
  /// In en, this message translates to:
  /// **'Completed matches'**
  String get completedMatches;

  /// No description provided for @noMatchesYet.
  ///
  /// In en, this message translates to:
  /// **'No matches yet'**
  String get noMatchesYet;

  /// No description provided for @createMatchToStart.
  ///
  /// In en, this message translates to:
  /// **'Create a match to get started'**
  String get createMatchToStart;

  /// No description provided for @createMatch.
  ///
  /// In en, this message translates to:
  /// **'Create Match'**
  String get createMatch;

  /// No description provided for @setupTeamA.
  ///
  /// In en, this message translates to:
  /// **'Set up Team A'**
  String get setupTeamA;

  /// No description provided for @setupTeamB.
  ///
  /// In en, this message translates to:
  /// **'Set up Team B'**
  String get setupTeamB;

  /// No description provided for @teamName.
  ///
  /// In en, this message translates to:
  /// **'Team name'**
  String get teamName;

  /// No description provided for @player.
  ///
  /// In en, this message translates to:
  /// **'Player {number}'**
  String player(int number);

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next — Team B'**
  String get next;

  /// No description provided for @startMatch.
  ///
  /// In en, this message translates to:
  /// **'Start Match'**
  String get startMatch;

  /// No description provided for @enterTeamName.
  ///
  /// In en, this message translates to:
  /// **'Enter team name'**
  String get enterTeamName;

  /// No description provided for @enterPlayerName.
  ///
  /// In en, this message translates to:
  /// **'Please enter your name'**
  String get enterPlayerName;

  /// No description provided for @toss.
  ///
  /// In en, this message translates to:
  /// **'Toss'**
  String get toss;

  /// No description provided for @tossSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Decide who shoots first'**
  String get tossSubtitle;

  /// No description provided for @tossWinner.
  ///
  /// In en, this message translates to:
  /// **'Who won the toss?'**
  String get tossWinner;

  /// No description provided for @shootFirst.
  ///
  /// In en, this message translates to:
  /// **'Shoot first'**
  String get shootFirst;

  /// No description provided for @defendFirst.
  ///
  /// In en, this message translates to:
  /// **'Defend first'**
  String get defendFirst;

  /// No description provided for @startInnings.
  ///
  /// In en, this message translates to:
  /// **'Start Innings'**
  String get startInnings;

  /// No description provided for @innings.
  ///
  /// In en, this message translates to:
  /// **'Innings {number}'**
  String innings(int number);

  /// No description provided for @pointName1.
  ///
  /// In en, this message translates to:
  /// **'Ootrai'**
  String get pointName1;

  /// No description provided for @pointName2.
  ///
  /// In en, this message translates to:
  /// **'Irattai'**
  String get pointName2;

  /// No description provided for @pointName3.
  ///
  /// In en, this message translates to:
  /// **'Murukki'**
  String get pointName3;

  /// No description provided for @pointName4.
  ///
  /// In en, this message translates to:
  /// **'Thalam'**
  String get pointName4;

  /// No description provided for @pointName5.
  ///
  /// In en, this message translates to:
  /// **'Kaavadi'**
  String get pointName5;

  /// No description provided for @pointName6.
  ///
  /// In en, this message translates to:
  /// **'Oottam'**
  String get pointName6;

  /// No description provided for @pointName7.
  ///
  /// In en, this message translates to:
  /// **'Pattam'**
  String get pointName7;

  /// No description provided for @outsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} / {total} out'**
  String outsCount(int count, int total);

  /// No description provided for @shooting.
  ///
  /// In en, this message translates to:
  /// **'Shooting'**
  String get shooting;

  /// No description provided for @nowShooting.
  ///
  /// In en, this message translates to:
  /// **'Now Shooting'**
  String get nowShooting;

  /// No description provided for @striker.
  ///
  /// In en, this message translates to:
  /// **'⚡ Striker'**
  String get striker;

  /// No description provided for @pointProgress.
  ///
  /// In en, this message translates to:
  /// **'Point progress'**
  String get pointProgress;

  /// No description provided for @recordThisBall.
  ///
  /// In en, this message translates to:
  /// **'Record this ball:'**
  String get recordThisBall;

  /// No description provided for @notDefended.
  ///
  /// In en, this message translates to:
  /// **'NOT DEFENDED'**
  String get notDefended;

  /// No description provided for @ballGotThrough.
  ///
  /// In en, this message translates to:
  /// **'Ball got through'**
  String get ballGotThrough;

  /// No description provided for @defended.
  ///
  /// In en, this message translates to:
  /// **'DEFENDED'**
  String get defended;

  /// No description provided for @ballWasBlocked.
  ///
  /// In en, this message translates to:
  /// **'Ball was blocked'**
  String get ballWasBlocked;

  /// No description provided for @moreNotDefended.
  ///
  /// In en, this message translates to:
  /// **'🔥  {count} more not-defended = Point!'**
  String moreNotDefended(int count);

  /// No description provided for @hintFirstBall.
  ///
  /// In en, this message translates to:
  /// **'{count} not-defended in a row = 1 point'**
  String hintFirstBall(int count);

  /// No description provided for @allPlayers.
  ///
  /// In en, this message translates to:
  /// **'All Players — {team}'**
  String allPlayers(String team);

  /// No description provided for @liveView.
  ///
  /// In en, this message translates to:
  /// **'Live view'**
  String get liveView;

  /// No description provided for @out.
  ///
  /// In en, this message translates to:
  /// **'OUT'**
  String get out;

  /// No description provided for @matchResult.
  ///
  /// In en, this message translates to:
  /// **'Match Result'**
  String get matchResult;

  /// No description provided for @winner.
  ///
  /// In en, this message translates to:
  /// **'🏆 Winner'**
  String get winner;

  /// No description provided for @teams.
  ///
  /// In en, this message translates to:
  /// **'Teams'**
  String get teams;

  /// No description provided for @ballByBall.
  ///
  /// In en, this message translates to:
  /// **'Ball by Ball'**
  String get ballByBall;

  /// No description provided for @defended_event.
  ///
  /// In en, this message translates to:
  /// **'Defended'**
  String get defended_event;

  /// No description provided for @notDefended_event.
  ///
  /// In en, this message translates to:
  /// **'Not Defended'**
  String get notDefended_event;

  /// No description provided for @point.
  ///
  /// In en, this message translates to:
  /// **'POINT'**
  String get point;

  /// No description provided for @matchNotFound.
  ///
  /// In en, this message translates to:
  /// **'Match not found'**
  String get matchNotFound;

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Error: {message}'**
  String error(String message);

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @tamil.
  ///
  /// In en, this message translates to:
  /// **'தமிழ்'**
  String get tamil;

  /// No description provided for @malayalam.
  ///
  /// In en, this message translates to:
  /// **'മലയാളം'**
  String get malayalam;

  /// No description provided for @createTeam.
  ///
  /// In en, this message translates to:
  /// **'Create Team'**
  String get createTeam;

  /// No description provided for @createTeamSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Build your squad of 7'**
  String get createTeamSubtitle;

  /// No description provided for @myTeams.
  ///
  /// In en, this message translates to:
  /// **'My Teams'**
  String get myTeams;

  /// No description provided for @myTeamsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your saved squads'**
  String get myTeamsSubtitle;

  /// No description provided for @noTeamsYet.
  ///
  /// In en, this message translates to:
  /// **'No teams yet'**
  String get noTeamsYet;

  /// No description provided for @createFirstTeam.
  ///
  /// In en, this message translates to:
  /// **'Create your first team to get started'**
  String get createFirstTeam;

  /// No description provided for @teamNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Team Name'**
  String get teamNameLabel;

  /// No description provided for @teamNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Thunder Hawks'**
  String get teamNameHint;

  /// No description provided for @selectCaptain.
  ///
  /// In en, this message translates to:
  /// **'Select Captain'**
  String get selectCaptain;

  /// No description provided for @captain.
  ///
  /// In en, this message translates to:
  /// **'Captain'**
  String get captain;

  /// No description provided for @playerSlot.
  ///
  /// In en, this message translates to:
  /// **'Player {number}'**
  String playerSlot(int number);

  /// No description provided for @searchPlayers.
  ///
  /// In en, this message translates to:
  /// **'Search registered players…'**
  String get searchPlayers;

  /// No description provided for @chooseFromList.
  ///
  /// In en, this message translates to:
  /// **'Choose from list'**
  String get chooseFromList;

  /// No description provided for @orTypeManually.
  ///
  /// In en, this message translates to:
  /// **'or type manually'**
  String get orTypeManually;

  /// No description provided for @registeredUsers.
  ///
  /// In en, this message translates to:
  /// **'Registered Players'**
  String get registeredUsers;

  /// No description provided for @noUsersFound.
  ///
  /// In en, this message translates to:
  /// **'No players found'**
  String get noUsersFound;

  /// No description provided for @teamCreated.
  ///
  /// In en, this message translates to:
  /// **'Team created!'**
  String get teamCreated;

  /// No description provided for @fillAllPlayers.
  ///
  /// In en, this message translates to:
  /// **'Fill all 7 player names'**
  String get fillAllPlayers;

  /// No description provided for @enterTeamNameError.
  ///
  /// In en, this message translates to:
  /// **'Enter a team name'**
  String get enterTeamNameError;

  /// No description provided for @deleteTeam.
  ///
  /// In en, this message translates to:
  /// **'Delete Team'**
  String get deleteTeam;

  /// No description provided for @confirmDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete this team?'**
  String get confirmDelete;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @profileSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Complete Your Profile'**
  String get profileSetupTitle;

  /// No description provided for @profileSetupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tell us a bit about yourself'**
  String get profileSetupSubtitle;

  /// No description provided for @playerNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Player Name'**
  String get playerNameLabel;

  /// No description provided for @playerNameHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your full name'**
  String get playerNameHint;

  /// No description provided for @mobileNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Mobile Number'**
  String get mobileNumberLabel;

  /// No description provided for @mobileNumberHint.
  ///
  /// In en, this message translates to:
  /// **'Enter 10-digit number'**
  String get mobileNumberHint;

  /// No description provided for @locationLabel.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get locationLabel;

  /// No description provided for @locationHint.
  ///
  /// In en, this message translates to:
  /// **'City or district'**
  String get locationHint;

  /// No description provided for @completeSetup.
  ///
  /// In en, this message translates to:
  /// **'Let\'s Play!'**
  String get completeSetup;

  /// No description provided for @profileSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile saved!'**
  String get profileSaved;

  /// No description provided for @enterValidMobile.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid 10-digit number'**
  String get enterValidMobile;

  /// No description provided for @enterLocation.
  ///
  /// In en, this message translates to:
  /// **'Please enter your location'**
  String get enterLocation;

  /// No description provided for @somethingWentWrong.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get somethingWentWrong;

  /// No description provided for @incorrectCredentials.
  ///
  /// In en, this message translates to:
  /// **'Incorrect email or password. Please try again.'**
  String get incorrectCredentials;

  /// No description provided for @emailAlreadyInUse.
  ///
  /// In en, this message translates to:
  /// **'This email is already registered.'**
  String get emailAlreadyInUse;

  /// No description provided for @weakPassword.
  ///
  /// In en, this message translates to:
  /// **'Password is too weak. Use at least 6 characters.'**
  String get weakPassword;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address.'**
  String get invalidEmail;

  /// No description provided for @tooManyRequests.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please try again later.'**
  String get tooManyRequests;

  /// No description provided for @noInternet.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Please check your network.'**
  String get noInternet;

  /// No description provided for @accountDisabled.
  ///
  /// In en, this message translates to:
  /// **'This account has been disabled. Contact support.'**
  String get accountDisabled;

  /// Edit profile page title
  ///
  /// In en, this message translates to:
  /// **'Edit Profile'**
  String get editProfile;

  /// Edit profile page subtitle
  ///
  /// In en, this message translates to:
  /// **'Update your player details'**
  String get editProfileSubtitle;

  /// Save changes button label
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get saveChanges;

  /// Undo last ball button label
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undoLastBall;

  /// Undo last ball button sub-label
  ///
  /// In en, this message translates to:
  /// **'Last ball'**
  String get undoLastBallSublabel;

  /// Shown when undo is tapped with empty history
  ///
  /// In en, this message translates to:
  /// **'Nothing to undo'**
  String get nothingToUndo;

  /// No description provided for @myStats.
  ///
  /// In en, this message translates to:
  /// **'My Stats'**
  String get myStats;

  /// No description provided for @matchesPlayed.
  ///
  /// In en, this message translates to:
  /// **'Played'**
  String get matchesPlayed;

  /// No description provided for @won.
  ///
  /// In en, this message translates to:
  /// **'Won'**
  String get won;

  /// No description provided for @lost.
  ///
  /// In en, this message translates to:
  /// **'Lost'**
  String get lost;

  /// No description provided for @winRate.
  ///
  /// In en, this message translates to:
  /// **'Win%'**
  String get winRate;

  /// No description provided for @pointsFor.
  ///
  /// In en, this message translates to:
  /// **'Pts For'**
  String get pointsFor;

  /// No description provided for @pointsAgainst.
  ///
  /// In en, this message translates to:
  /// **'Pts Against'**
  String get pointsAgainst;

  /// No description provided for @noMatchesYet2.
  ///
  /// In en, this message translates to:
  /// **'No matches found yet'**
  String get noMatchesYet2;

  /// No description provided for @teamStats.
  ///
  /// In en, this message translates to:
  /// **'Team Stats'**
  String get teamStats;

  /// No description provided for @editTeam.
  ///
  /// In en, this message translates to:
  /// **'Edit Team'**
  String get editTeam;

  /// No description provided for @saveTeam.
  ///
  /// In en, this message translates to:
  /// **'Save Team'**
  String get saveTeam;

  /// No description provided for @playerProfile.
  ///
  /// In en, this message translates to:
  /// **'Player Profile'**
  String get playerProfile;

  /// No description provided for @tapToSetCaptain.
  ///
  /// In en, this message translates to:
  /// **'Tap to set captain'**
  String get tapToSetCaptain;

  /// No description provided for @editMode.
  ///
  /// In en, this message translates to:
  /// **'Edit mode'**
  String get editMode;

  /// No description provided for @pauseMatch.
  ///
  /// In en, this message translates to:
  /// **'Pause Match'**
  String get pauseMatch;

  /// No description provided for @resumeMatch.
  ///
  /// In en, this message translates to:
  /// **'Resume Match'**
  String get resumeMatch;

  /// No description provided for @matchPaused.
  ///
  /// In en, this message translates to:
  /// **'Match is paused'**
  String get matchPaused;

  /// No description provided for @targetBanner.
  ///
  /// In en, this message translates to:
  /// **'Need {count} more to win'**
  String targetBanner(int count);

  /// No description provided for @chasingTeam.
  ///
  /// In en, this message translates to:
  /// **'Chasing: {team}'**
  String chasingTeam(String team);

  /// No description provided for @watchCount.
  ///
  /// In en, this message translates to:
  /// **'{count} watching'**
  String watchCount(int count);

  /// No description provided for @leaderboard.
  ///
  /// In en, this message translates to:
  /// **'Leaderboard'**
  String get leaderboard;

  /// No description provided for @leaderboardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Top performers'**
  String get leaderboardSubtitle;

  /// No description provided for @mostWins.
  ///
  /// In en, this message translates to:
  /// **'Most Wins'**
  String get mostWins;

  /// No description provided for @mostPlayed.
  ///
  /// In en, this message translates to:
  /// **'Most Played'**
  String get mostPlayed;

  /// No description provided for @noLeaderboardData.
  ///
  /// In en, this message translates to:
  /// **'No data yet'**
  String get noLeaderboardData;

  /// No description provided for @shareScorecard.
  ///
  /// In en, this message translates to:
  /// **'Share Scorecard'**
  String get shareScorecard;

  /// No description provided for @sharingScorecard.
  ///
  /// In en, this message translates to:
  /// **'Sharing...'**
  String get sharingScorecard;

  /// No description provided for @headToHead.
  ///
  /// In en, this message translates to:
  /// **'Head to Head'**
  String get headToHead;

  /// No description provided for @headToHeadVs.
  ///
  /// In en, this message translates to:
  /// **'{a} vs {b}'**
  String headToHeadVs(String a, String b);

  /// No description provided for @noH2HData.
  ///
  /// In en, this message translates to:
  /// **'No head-to-head data yet'**
  String get noH2HData;

  /// No description provided for @tournaments.
  ///
  /// In en, this message translates to:
  /// **'Tournaments'**
  String get tournaments;

  /// No description provided for @tournamentSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Organise competitions'**
  String get tournamentSubtitle;

  /// No description provided for @openTournaments.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get openTournaments;

  /// No description provided for @activeTournaments.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get activeTournaments;

  /// No description provided for @completedTournaments.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completedTournaments;

  /// No description provided for @createTournament.
  ///
  /// In en, this message translates to:
  /// **'Create Tournament'**
  String get createTournament;

  /// No description provided for @joinTournament.
  ///
  /// In en, this message translates to:
  /// **'Join Tournament'**
  String get joinTournament;

  /// No description provided for @tournamentFormat.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get tournamentFormat;

  /// No description provided for @knockout.
  ///
  /// In en, this message translates to:
  /// **'Knockout'**
  String get knockout;

  /// No description provided for @roundRobin.
  ///
  /// In en, this message translates to:
  /// **'Round Robin'**
  String get roundRobin;

  /// No description provided for @startTournament.
  ///
  /// In en, this message translates to:
  /// **'Start Tournament'**
  String get startTournament;

  /// No description provided for @teamsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} teams'**
  String teamsCount(int count);

  /// No description provided for @standings.
  ///
  /// In en, this message translates to:
  /// **'Standings'**
  String get standings;

  /// No description provided for @played.
  ///
  /// In en, this message translates to:
  /// **'P'**
  String get played;

  /// No description provided for @points.
  ///
  /// In en, this message translates to:
  /// **'Pts'**
  String get points;

  /// No description provided for @watchAdUnlock.
  ///
  /// In en, this message translates to:
  /// **'Watch a short ad to unlock'**
  String get watchAdUnlock;

  /// No description provided for @removeAdsHour.
  ///
  /// In en, this message translates to:
  /// **'Remove ads for 1 hour'**
  String get removeAdsHour;

  /// No description provided for @adFreeActive.
  ///
  /// In en, this message translates to:
  /// **'Ad-free for {minutes} more min'**
  String adFreeActive(int minutes);

  /// No description provided for @detailedStats.
  ///
  /// In en, this message translates to:
  /// **'Detailed stats'**
  String get detailedStats;

  /// No description provided for @avgPointsPerMatch.
  ///
  /// In en, this message translates to:
  /// **'Avg points / match'**
  String get avgPointsPerMatch;

  /// No description provided for @pointDifference.
  ///
  /// In en, this message translates to:
  /// **'Point difference'**
  String get pointDifference;

  /// No description provided for @teamLimitTitle.
  ///
  /// In en, this message translates to:
  /// **'Team limit reached'**
  String get teamLimitTitle;

  /// No description provided for @teamLimitBody.
  ///
  /// In en, this message translates to:
  /// **'You can keep {count} teams for free. Watch a short ad to create more teams for 24 hours.'**
  String teamLimitBody(int count);

  /// No description provided for @adNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'No ad is available right now. Please try again in a moment.'**
  String get adNotAvailable;

  /// No description provided for @unlockedThanks.
  ///
  /// In en, this message translates to:
  /// **'Unlocked. Thanks for supporting the app!'**
  String get unlockedThanks;

  /// No description provided for @tournamentLimitTitle.
  ///
  /// In en, this message translates to:
  /// **'Tournament limit reached'**
  String get tournamentLimitTitle;

  /// No description provided for @tournamentLimitBody.
  ///
  /// In en, this message translates to:
  /// **'You can create {count} tournaments for free. Watch a short ad to create more for 24 hours.'**
  String tournamentLimitBody(int count);

  /// No description provided for @periodAllTime.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get periodAllTime;

  /// No description provided for @periodThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get periodThisMonth;

  /// No description provided for @periodThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get periodThisWeek;

  /// No description provided for @exportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export as CSV'**
  String get exportCsv;

  /// No description provided for @sudokuTitle.
  ///
  /// In en, this message translates to:
  /// **'Play Sudoku'**
  String get sudokuTitle;

  /// No description provided for @sudokuSubtitle.
  ///
  /// In en, this message translates to:
  /// **'1 free hint · 3 lives · watch an ad for more'**
  String get sudokuSubtitle;

  /// No description provided for @sudokuHintFree.
  ///
  /// In en, this message translates to:
  /// **'Free hint'**
  String get sudokuHintFree;

  /// No description provided for @sudokuHintAd.
  ///
  /// In en, this message translates to:
  /// **'Hint · watch ad'**
  String get sudokuHintAd;

  /// No description provided for @sudokuNewGame.
  ///
  /// In en, this message translates to:
  /// **'New game'**
  String get sudokuNewGame;

  /// No description provided for @sudokuEasy.
  ///
  /// In en, this message translates to:
  /// **'Easy'**
  String get sudokuEasy;

  /// No description provided for @sudokuMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get sudokuMedium;

  /// No description provided for @sudokuHard.
  ///
  /// In en, this message translates to:
  /// **'Hard'**
  String get sudokuHard;

  /// No description provided for @sudokuExtraHard.
  ///
  /// In en, this message translates to:
  /// **'Extra hard'**
  String get sudokuExtraHard;

  /// No description provided for @sudokuExpert.
  ///
  /// In en, this message translates to:
  /// **'Expert'**
  String get sudokuExpert;

  /// No description provided for @sudokuExtreme.
  ///
  /// In en, this message translates to:
  /// **'Extreme'**
  String get sudokuExtreme;

  /// No description provided for @walletTitle.
  ///
  /// In en, this message translates to:
  /// **'coins'**
  String get walletTitle;

  /// No description provided for @dailyCheckin.
  ///
  /// In en, this message translates to:
  /// **'Daily check-in'**
  String get dailyCheckin;

  /// No description provided for @claimCoins.
  ///
  /// In en, this message translates to:
  /// **'Claim +{n} coins'**
  String claimCoins(int n);

  /// No description provided for @claimDouble.
  ///
  /// In en, this message translates to:
  /// **'Claim ×2 (+{n}) · watch ad'**
  String claimDouble(int n);

  /// No description provided for @claimedToday.
  ///
  /// In en, this message translates to:
  /// **'Claimed · come back tomorrow'**
  String get claimedToday;

  /// No description provided for @moreCoins.
  ///
  /// In en, this message translates to:
  /// **'Earn more coins'**
  String get moreCoins;

  /// No description provided for @watchForCoins.
  ///
  /// In en, this message translates to:
  /// **'Watch ad · +{n} coins'**
  String watchForCoins(int n);

  /// No description provided for @adsLeftToday.
  ///
  /// In en, this message translates to:
  /// **'{n} left today'**
  String adsLeftToday(int n);

  /// No description provided for @coinsEarnHint.
  ///
  /// In en, this message translates to:
  /// **'Earn coins from daily check-in, solving Sudoku and optional ads. Spend them to unlock extras without an ad.'**
  String get coinsEarnHint;

  /// No description provided for @coinsEarned.
  ///
  /// In en, this message translates to:
  /// **'+{n} coins'**
  String coinsEarned(int n);

  /// No description provided for @unlockChooseTitle.
  ///
  /// In en, this message translates to:
  /// **'Unlock this'**
  String get unlockChooseTitle;

  /// No description provided for @unlockChooseBody.
  ///
  /// In en, this message translates to:
  /// **'Watch a short ad or spend coins (you have {n}).'**
  String unlockChooseBody(int n);

  /// No description provided for @unlockNotEnoughCoins.
  ///
  /// In en, this message translates to:
  /// **'Watch a short ad, or earn coins: you need {cost}, you have {balance}.'**
  String unlockNotEnoughCoins(int cost, int balance);

  /// No description provided for @spendCoins.
  ///
  /// In en, this message translates to:
  /// **'{n} coins'**
  String spendCoins(int n);

  /// No description provided for @watchAd.
  ///
  /// In en, this message translates to:
  /// **'Watch ad'**
  String get watchAd;

  /// No description provided for @sudokuDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get sudokuDaily;

  /// No description provided for @sudokuDailyDone.
  ///
  /// In en, this message translates to:
  /// **'Daily done'**
  String get sudokuDailyDone;

  /// No description provided for @sudokuStreak.
  ///
  /// In en, this message translates to:
  /// **'Streak: {n}'**
  String sudokuStreak(int n);

  /// No description provided for @sudokuStash.
  ///
  /// In en, this message translates to:
  /// **'Saved: {h} hints, {l} lives'**
  String sudokuStash(int h, int l);

  /// No description provided for @sudokuBonus.
  ///
  /// In en, this message translates to:
  /// **'Bonus · watch ad'**
  String get sudokuBonus;

  /// No description provided for @sudokuDailySolvedBody.
  ///
  /// In en, this message translates to:
  /// **'Daily challenge complete! Streak: {n}. Watch an ad to save 2 hints and 1 life for later.'**
  String sudokuDailySolvedBody(int n);

  /// No description provided for @sudokuHintSaved.
  ///
  /// In en, this message translates to:
  /// **'Use saved hint ({n})'**
  String sudokuHintSaved(int n);

  /// No description provided for @sponsorPresented.
  ///
  /// In en, this message translates to:
  /// **'Presented by'**
  String get sponsorPresented;

  /// No description provided for @themeColors.
  ///
  /// In en, this message translates to:
  /// **'App colours'**
  String get themeColors;

  /// No description provided for @themeColorsBody.
  ///
  /// In en, this message translates to:
  /// **'Pick any two colours for the header gradient, preview them free, then watch a short ad to apply. Each colour change needs an ad.'**
  String get themeColorsBody;

  /// No description provided for @themeColorsUnlock.
  ///
  /// In en, this message translates to:
  /// **'Watch ad to apply colours'**
  String get themeColorsUnlock;

  /// No description provided for @themeColorFirst.
  ///
  /// In en, this message translates to:
  /// **'Colour 1 (dark end)'**
  String get themeColorFirst;

  /// No description provided for @themeColorSecond.
  ///
  /// In en, this message translates to:
  /// **'Colour 2 (bright end)'**
  String get themeColorSecond;

  /// No description provided for @themePresets.
  ///
  /// In en, this message translates to:
  /// **'Presets'**
  String get themePresets;

  /// No description provided for @themeApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get themeApply;

  /// No description provided for @themeReset.
  ///
  /// In en, this message translates to:
  /// **'Reset to green'**
  String get themeReset;

  /// No description provided for @sudokuGameOverTitle.
  ///
  /// In en, this message translates to:
  /// **'Out of lives'**
  String get sudokuGameOverTitle;

  /// No description provided for @sudokuGameOverBody.
  ///
  /// In en, this message translates to:
  /// **'Watch a short ad to get an extra life and keep playing, or start a new game.'**
  String get sudokuGameOverBody;

  /// No description provided for @sudokuExtraLife.
  ///
  /// In en, this message translates to:
  /// **'Extra life · watch ad'**
  String get sudokuExtraLife;

  /// No description provided for @sudokuSolvedTitle.
  ///
  /// In en, this message translates to:
  /// **'Solved!'**
  String get sudokuSolvedTitle;

  /// No description provided for @sudokuSolvedBody.
  ///
  /// In en, this message translates to:
  /// **'Great job! You solved the puzzle.'**
  String get sudokuSolvedBody;

  /// No description provided for @sudokuErase.
  ///
  /// In en, this message translates to:
  /// **'Erase'**
  String get sudokuErase;

  /// No description provided for @sudokuLives.
  ///
  /// In en, this message translates to:
  /// **'Lives'**
  String get sudokuLives;

  /// No description provided for @sudokuPickCell.
  ///
  /// In en, this message translates to:
  /// **'Tap a cell first'**
  String get sudokuPickCell;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ml', 'ta'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ml':
      return AppLocalizationsMl();
    case 'ta':
      return AppLocalizationsTa();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
