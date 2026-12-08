import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/l10n/locale_provider.dart';
import 'sudoku_progress.dart';

class SudokuProgress {
  const SudokuProgress({
    this.streak = 0,
    this.best = 0,
    this.lastDaily = 0,
    this.hints = 0,
    this.lives = 0,
  });

  final int streak;
  final int best;
  final int lastDaily;

  /// Hints / extra lives saved up (earned by watching ads), spent before
  /// another ad is requested.
  final int hints;
  final int lives;

  bool dailyDone(DateTime now) => lastDaily == dayKey(now);
  int currentStreak(DateTime now) =>
      visibleStreak(last: lastDaily, streak: streak, today: dayKey(now));
}

final sudokuProgressProvider =
    StateNotifierProvider<SudokuProgressNotifier, SudokuProgress>((ref) {
      return SudokuProgressNotifier(ref.watch(sharedPreferencesProvider));
    });

class SudokuProgressNotifier extends StateNotifier<SudokuProgress> {
  SudokuProgressNotifier(this._p)
    : super(
        SudokuProgress(
          streak: _p.getInt('sudoku_streak') ?? 0,
          best: _p.getInt('sudoku_best_streak') ?? 0,
          lastDaily: _p.getInt('sudoku_last_daily') ?? 0,
          hints: _p.getInt('sudoku_stash_hints') ?? 0,
          lives: _p.getInt('sudoku_stash_lives') ?? 0,
        ),
      );

  final SharedPreferences _p;

  void _save(SudokuProgress s) {
    state = s;
    _p.setInt('sudoku_streak', s.streak);
    _p.setInt('sudoku_best_streak', s.best);
    _p.setInt('sudoku_last_daily', s.lastDaily);
    _p.setInt('sudoku_stash_hints', s.hints);
    _p.setInt('sudoku_stash_lives', s.lives);
  }

  /// Records a solved daily challenge and returns the new streak.
  int completeDaily(DateTime now) {
    final today = dayKey(now);
    final n = nextStreak(
      last: state.lastDaily,
      streak: state.streak,
      today: today,
    );
    _save(
      SudokuProgress(
        streak: n,
        best: n > state.best ? n : state.best,
        lastDaily: today,
        hints: state.hints,
        lives: state.lives,
      ),
    );
    return n;
  }

  void addStash({int hints = 0, int lives = 0}) => _save(
    SudokuProgress(
      streak: state.streak,
      best: state.best,
      lastDaily: state.lastDaily,
      hints: state.hints + hints,
      lives: state.lives + lives,
    ),
  );

  /// Spends one saved hint. False when none are saved.
  bool useHint() {
    if (state.hints <= 0) return false;
    addStash(hints: -1);
    return true;
  }

  bool useLife() {
    if (state.lives <= 0) return false;
    addStash(lives: -1);
    return true;
  }
}
