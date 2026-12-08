import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:oona_panthu/app/features/sudoku/domain/sudoku_logic.dart';
import 'package:oona_panthu/app/features/sudoku/domain/sudoku_progress.dart';
import 'package:oona_panthu/app/features/sudoku/domain/sudoku_progress_notifier.dart';
import 'package:oona_panthu/app/features/sponsor/sponsor.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('streak grows day by day and resets after a gap', () {
    expect(nextStreak(last: 0, streak: 0, today: 20261201), 1);
    expect(nextStreak(last: 20261130, streak: 4, today: 20261201), 5);
    expect(nextStreak(last: 20261201, streak: 5, today: 20261201), 5);
    expect(nextStreak(last: 20261128, streak: 9, today: 20261201), 1);
    expect(previousDayKey(20270101), 20261231);
    expect(visibleStreak(last: 20261128, streak: 9, today: 20261201), 0);
    expect(visibleStreak(last: 20261130, streak: 9, today: 20261201), 9);
  });

  test('daily puzzle is the same for the same day seed', () {
    final a = SudokuLogic.generate(SudokuDifficulty.hard, random: Random(20261201));
    final b = SudokuLogic.generate(SudokuDifficulty.hard, random: Random(20261201));
    expect(a.puzzle, b.puzzle);
    expect(a.solution, b.solution);
  });

  test('saved hints and lives persist and are spent one by one', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    final n = SudokuProgressNotifier(p);
    expect(n.useHint(), isFalse);
    n.addStash(hints: 2, lives: 1);
    expect(SudokuProgressNotifier(p).state.hints, 2);
    expect(n.useHint(), isTrue);
    expect(n.useLife(), isTrue);
    expect(n.useLife(), isFalse);
    final streak = n.completeDaily(DateTime(2026, 12, 1));
    expect(streak, 1);
    expect(n.state.dailyDone(DateTime(2026, 12, 1)), isTrue);
    expect(n.completeDaily(DateTime(2026, 12, 2)), 2);
  });

  test('sponsor shows only when active and named', () {
    expect(Sponsor.fromMap(null), isNull);
    expect(Sponsor.fromMap({'active': false, 'name': 'A'}), isNull);
    expect(Sponsor.fromMap({'active': true, 'name': ' '}), isNull);
    final s = Sponsor.fromMap({'active': true, 'name': 'Kerala Sweets'});
    expect(s?.name, 'Kerala Sweets');
  });
}
