import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:oona_panthu/app/features/sudoku/domain/sudoku_logic.dart';

void main() {
  bool isCompleteValid(List<int> g) {
    for (var i = 0; i < 81; i++) {
      if (g[i] < 1 || g[i] > 9) return false;
      if (!SudokuLogic.isValidPlacement(g, i, g[i])) return false;
    }
    return true;
  }

  group('SudokuLogic', () {
    for (final d in SudokuDifficulty.values) {
      test('${d.name}: solution is valid and puzzle has one solution', () {
        final p = SudokuLogic.generate(d, random: Random(7));
        expect(isCompleteValid(p.solution), isTrue);
        // Every given cell matches the solution.
        for (var i = 0; i < 81; i++) {
          if (p.puzzle[i] != 0) expect(p.puzzle[i], p.solution[i]);
        }
        expect(p.puzzle.where((v) => v == 0).length, d.blanks);
        expect(SudokuLogic.countSolutions(p.puzzle, limit: 2), 1);
        expect(SudokuLogic.solve(p.puzzle), p.solution);
      });
    }

    test('detects invalid placement and unsolvable grid', () {
      final g = List<int>.filled(81, 0);
      g[0] = 5;
      expect(SudokuLogic.isValidPlacement(g, 1, 5), isFalse); // same row
      expect(SudokuLogic.isValidPlacement(g, 9, 5), isFalse); // same column
      expect(SudokuLogic.isValidPlacement(g, 10, 5), isFalse); // same box
      expect(SudokuLogic.isValidPlacement(g, 40, 5), isTrue);
      g[1] = 5; // two 5s in a row
      expect(SudokuLogic.countSolutions(g), 0);
      expect(SudokuLogic.solve(g), isNull);
    });
  });
}
