# VaraLive / Onam Panthu — Game Rules for a 3D Version

Scoring rules are derived from the app code (`applyBall`, `AppConstants`, `MatchEntity`).
Physics, controls and camera sections (11) are design suggestions, not rules from the code.

## 1. Overview
- Traditional Onam ball game (Onam Panthu) between two teams of 7 players each.
- One team is **batting**: its players take turns as striker. The other team is **defending**.
- The match is a back-and-forth of innings. First team to **7 points** wins. There is no innings limit.

## 2. Teams and Squad
- Each team has 7 starters and 2 substitutes (squad of 9, `squadSize = 9`).
- Only the 7 starters take part in the order of play. Substitutes are for roster management.
- Players have an index 0–6, which sets the batting order.

## 3. Match Setup
1. **Toss.** The winner chooses to **shoot first** (bat) or to defend first. The other team takes the opposite role.
2. **Optional clean-sweep rule** (`cleanSweepRuleEnabled`, off by default) — see section 8.
3. Start state: scores 0–0, innings 1, outs 0, striker = player 0.

## 4. Core Mechanic: One Ball
Each ball is one attempt by the current striker, with exactly two outcomes:

| Outcome | Meaning | Effect |
|---|---|---|
| **Not defended** | The shot got past the defenders | +1 to the striker's streak and cumulative count |
| **Defended** | A defender stopped or caught it | Striker is **out immediately** |

In 3D, define "defended" in physics (e.g. defender intercepts or catches the ball). Keep the outcome binary.

## 5. Scoring
- **3 consecutive not-defended balls by the same striker = 1 team point.**
- After the point the streak resets to 0 and the striker **keeps batting**.
- A separate cumulative counter (`totalConsecutive`) runs through the innings and never resets. Use it for stats only.

## 6. Outs and Striker Rotation
- One defended ball = out (`defendedCountForOut = 1`).
- On an out: streak resets to 0, `outsCount` +1, next player in order (index + 1) becomes striker.
- A striker who is not out stays batting.

## 7. Innings Change
- When **all 7 batters are out**, the innings ends.
- Teams swap roles, innings +1, outs reset to 0, striker resets to player 0, streak counters clear.
- **Scores carry forward** and are never reset.

## 8. Winning
- First team to **7 points** wins. Checked after every ball, so a game can end mid-innings.

### Optional clean-sweep rule
Applies only when enabled, and only if the first-innings shooter reaches 7 in **innings 1**, before the opponent has batted.
1. The win is deferred.
2. Teams swap; the opponent gets **one chase innings**. The sweeper is recorded as `sweepClinchedTeamId`.
3. During the chase only the chaser's score matters:
   - Chaser reaches 7 → **tie** (`isTie`), match doesn't count, **rematch** needed.
   - Chaser is all out (7 outs) below 7 → **sweeper wins**.
4. No further innings swap; the chase ends the match either way.

## 9. Undo
- The scorer can undo the last ball: restores the previous match snapshot and deletes that ball's event.
- Optional in a 3D game (useful for disputes/replays).

## 10. Match Record and Stats
Each ball event stores: striker index, not-defended flag, point-awarded flag, out flag, timestamp, innings number.
At match end, update career stats: matches played, matches won, points for, points against.

## 11. Suggested 3D Design (suggestions)

**Arena**
- Open field; striker's batting spot at one end, 7 defenders spread around the field.
- Waiting area for batters yet to bat, with the next striker highlighted.

**Ball physics**
- Striker hits/throws using a timing + power + direction mechanic.
- Defended = a defender gets a hand/body on the ball or catches it before it passes a boundary or lands in a defined zone. Everything else = not defended.

**Controls and camera**
- Batting: aim, then time a button press for power.
- Defending: move a defender, press to intercept/catch.
- Cameras: behind-the-striker and overhead tactical.

**HUD**
- Team scores out of 7; striker streak (0/3, 1/3, 2/3); outs out of 7; innings number.
- "OUT!" and "POINT!" animations; banner for tie / sweep chase when enabled.

**Modes**
- Local two-player, online multiplayer, vs AI (defender intercept probability scales with difficulty).

## 12. Constants
```
playersPerTeam = 7
squadSize = 9
pointsToWin = 7
consecutiveForPoint = 3
defendedCountForOut = 1
```

## 13. Core Loop Pseudocode
```
onBall(outcome):
  if outcome == NOT_DEFENDED:
    streak[striker]++; total[striker]++
    if streak[striker] == 3:
      battingScore++; streak[striker] = 0
  else:
    streak[striker] = 0; outs++; striker++

  if cleanSweep chase in progress:
    if chaserScore >= 7 -> tie, rematch
    elif outs == 7      -> sweeper wins
    return

  if battingScore >= 7:
    if cleanSweepEnabled and innings == 1 -> start chase innings
    else -> batting team wins; return

  if outs == 7:
    swap roles; innings++; reset outs, striker=0, streaks
```
