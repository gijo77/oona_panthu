/// Static copy for the Settings pages (Rules & Regulations, Game Method, Help).
///
/// Scoring rules follow the app's state machine (3 consecutive not-defended
/// balls = 1 point, first to 7). Wording is adapted from the live site's
/// section structure. Review with the organizers before release.
library;

class RuleSection {
  const RuleSection(this.title, this.points);
  final String title;
  final List<String> points;
}

const String kRulesUpdated = 'Last updated: December 2026';

const List<RuleSection> kRuleSections = [
  RuleSection('Game Objective', [
    'Onapanthu is a traditional game between two teams. One team hits (shoots) while the other defends.',
    'The first team to reach 7 points wins a Pattam. In Murai format, the team with more total points after the agreed number of Murai wins.',
  ]),
  RuleSection('Player Rules', [
    'Each team has 7 players on the field and up to 2 substitutes (squad of 9).',
    'Players are numbered 1–7 and take their turn in that batting order.',
    'Each player has a role: Hand Hitter, Leg Hitter or All Rounder.',
  ]),
  RuleSection('Turn Rules', [
    'The current striker plays one ball at a time. Each ball has exactly one result: not defended or defended.',
    'A striker who is not out keeps the turn and continues.',
    'When a striker is out, the next player in order becomes the striker.',
  ]),
  RuleSection('Scoring Rules', [
    '3 consecutive not-defended balls by the same striker = 1 team point.',
    'After a point the streak resets to 0 and the same striker keeps batting.',
    'Total consecutive balls are also counted separately for player statistics.',
  ]),
  RuleSection('Valid Actions', [
    'A ball is not defended when it passes the defenders.',
    'A ball is defended when a defender stops or catches it.',
    'The scorer may undo the last ball to correct a mistake.',
  ]),
  RuleSection('Invalid Actions', [
    'A ball that is interfered with unfairly can be replayed by the scorer or organizer.',
    'Scores must only be entered by the match scorer. Spectators have view-only access.',
  ]),
  RuleSection('Substitution Rules', [
    'Up to 2 substitutes can be registered per team.',
    'Only the 7 starters take part in the batting order unless a substitute replaces a starter before the match starts.',
  ]),
  RuleSection('Penalty Rules', [
    'Penalties for misconduct are decided by the tournament organizer and match officials.',
    'A team that does not turn up may be recorded as a cancelled match with a reason.',
  ]),
  RuleSection('Match Completion', [
    'A defended ball is an immediate out. When all 7 players are out the innings ends.',
    'At the end of an innings the teams swap roles. Scores carry forward and are never reset.',
    'A match ends when a team reaches 7 points (Pattam) or the agreed number of Murai are complete.',
  ]),
  RuleSection('Winner Determination', [
    'Pattam: the first team to 7 points wins. In a series, the team that wins more Pattams wins the match.',
    'Murai: the team with more total points wins. A level score is a draw.',
    'Optional clean-sweep rule: if the first team reaches 7 before the opponent has batted, the opponent gets one innings to chase. Reaching 7 makes it a tie and a rematch is played.',
  ]),
  RuleSection('Tournament Rules', [
    'Formats include knockout, round-robin and bracket tournaments.',
    'The organizer controls team selection and match scheduling.',
    'Standings award points for wins; ties are replayed where required.',
  ]),
  RuleSection('Fair Play', [
    'Play in the spirit of the game and respect opponents, officials and spectators.',
    'Use the correct ball type agreed for the match (Leather, Cloth or Rubber).',
  ]),
  RuleSection('Dispute Handling', [
    'Raise disputes with the match organizer immediately after the ball in question.',
    'The organizer decision is final. Corrections can be made by undoing the last ball.',
  ]),
];

class HowToStep {
  const HowToStep(this.title, this.body);
  final String title;
  final String body;
}

const List<HowToStep> kHowToPlay = [
  HowToStep('1. Team formation',
      'Two teams of 7 players (plus up to 2 substitutes). Each player is a Hand Hitter, Leg Hitter or All Rounder.'),
  HowToStep('2. Toss',
      'The toss winner chooses to shoot first or defend first.'),
  HowToStep('3. Game formats',
      'Pattam: first to 7 points wins (a series is best of N Pattams).\nMurai: each team plays 3–7 innings (Murai) and the team with more total points wins.'),
  HowToStep('4. A turn',
      'The striker plays ball by ball. Not defended: the streak grows. Defended: the striker is out and the next player in order comes in.'),
  HowToStep('5. Scoring',
      '3 consecutive not-defended balls by one striker = 1 team point. The streak then resets and the striker continues.'),
  HowToStep('6. Innings change',
      'When all 7 players are out the teams swap sides. Scores carry forward.'),
  HowToStep('7. Winning',
      'Reach 7 points first (Pattam) or lead on total points after the agreed Murai (Murai).'),
  HowToStep('8. Ball types',
      'Matches can be played with a Leather, Cloth or Rubber ball.'),
];

class FaqItem {
  const FaqItem(this.q, this.a);
  final String q;
  final String a;
}

const List<FaqItem> kFaqs = [
  FaqItem('How do I start a match?',
      'Open Matches and tap +, choose both teams, then set the format, ball and optional schedule under Match setup.'),
  FaqItem('How do I cancel a match?',
      'In Matches > Upcoming, tap the ⋮ menu on a match you created and choose Cancel match, then pick a reason.'),
  FaqItem('Can I undo a wrong ball?',
      'Yes. The scorer can undo the last ball during live scoring.'),
  FaqItem('How do I set my player role?',
      'Open Edit profile and pick Hand Hitter, Leg Hitter or All Rounder.'),
];

/// Organizer hotline shown on the Help page. Leave empty to hide the contact card.
const String kHelpPhone = '';
const String kAppVersion = '1.2.10';
