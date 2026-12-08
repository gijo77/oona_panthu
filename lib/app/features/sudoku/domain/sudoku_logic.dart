import 'dart:math';

/// Pure-Dart Sudoku generation and solving (no Flutter imports).
///
/// Grids are flat lists of 81 ints, row-major, 0 = empty.
enum SudokuDifficulty {
  easy(38),
  medium(46),
  hard(52),
  extraHard(55),
  expert(57),
  extreme(59);

  const SudokuDifficulty(this.blanks);

  /// How many cells are removed from the solved grid.
  final int blanks;
}

class SudokuPuzzle {
  const SudokuPuzzle({required this.puzzle, required this.solution});

  /// Starting grid with blanks as 0.
  final List<int> puzzle;

  /// The unique full solution.
  final List<int> solution;
}

abstract final class SudokuLogic {
  static const size = 9;
  static const cells = 81;

  static int row(int i) => i ~/ size;
  static int col(int i) => i % size;
  static int box(int i) => (row(i) ~/ 3) * 3 + col(i) ~/ 3;

  /// Generates a puzzle with exactly one solution.
  static SudokuPuzzle generate(SudokuDifficulty difficulty, {Random? random}) {
    final rng = random ?? Random();
    // The hardest levels can't always be reached in one random pass, so retry
    // with a fresh grid and keep the attempt with the most blanks.
    SudokuPuzzle? best;
    var bestBlanks = -1;
    for (var attempt = 0; attempt < 40; attempt++) {
      final solution = _solve(List.filled(cells, 0), rng: rng)!;
      final puzzle = List<int>.of(solution);
      final order = List<int>.generate(cells, (i) => i)..shuffle(rng);
      var removed = 0;
      for (final i in order) {
        if (removed >= difficulty.blanks) break;
        final keep = puzzle[i];
        puzzle[i] = 0;
        if (countSolutions(puzzle, limit: 2) == 1) {
          removed++;
        } else {
          puzzle[i] = keep;
        }
      }
      if (removed > bestBlanks) {
        bestBlanks = removed;
        best = SudokuPuzzle(puzzle: puzzle, solution: solution);
      }
      if (removed >= difficulty.blanks) break;
    }
    return best!;
  }

  /// True when placing [value] at [index] breaks no row, column or box rule
  /// (ignores the cell's own current value).
  static bool isValidPlacement(List<int> grid, int index, int value) {
    final r = row(index), c = col(index), b = box(index);
    for (var i = 0; i < cells; i++) {
      if (i == index) continue;
      if (grid[i] != value) continue;
      if (row(i) == r || col(i) == c || box(i) == b) return false;
    }
    return true;
  }

  /// Number of solutions of [grid], stopping once [limit] is reached.
  static int countSolutions(List<int> grid, {int limit = 2}) {
    final s = _Search(grid, limit: limit);
    return s.valid ? s.run() : 0;
  }

  /// First solution of [grid], or null when it has none.
  static List<int>? solve(List<int> grid) => _solve(grid);

  static List<int>? _solve(List<int> grid, {Random? rng}) {
    final s = _Search(grid, limit: 1, rng: rng, keepSolution: true);
    if (!s.valid) return null;
    return s.run() == 0 ? null : s.solution;
  }
}

class _Search {
  _Search(
    List<int> grid, {
    required this.limit,
    this.rng,
    this.keepSolution = false,
  }) : g = List<int>.of(grid) {
    for (var i = 0; i < SudokuLogic.cells; i++) {
      final v = g[i];
      if (v == 0) continue;
      final bit = 1 << v;
      final r = SudokuLogic.row(i),
          c = SudokuLogic.col(i),
          b = SudokuLogic.box(i);
      if ((rows[r] | cols[c] | boxes[b]) & bit != 0) {
        valid = false;
        return;
      }
      rows[r] |= bit;
      cols[c] |= bit;
      boxes[b] |= bit;
    }
  }

  final int limit;
  final Random? rng;
  final bool keepSolution;
  final List<int> g;
  final rows = List<int>.filled(9, 0);
  final cols = List<int>.filled(9, 0);
  final boxes = List<int>.filled(9, 0);
  bool valid = true;
  int count = 0;
  List<int>? solution;

  int run() {
    _go();
    return count;
  }

  static int _bits(int x) {
    var n = 0;
    while (x != 0) {
      x &= x - 1;
      n++;
    }
    return n;
  }

  void _go() {
    if (count >= limit) return;
    var best = -1, bestMask = 0, bestCount = 10;
    for (var i = 0; i < SudokuLogic.cells; i++) {
      if (g[i] != 0) continue;
      final used =
          rows[SudokuLogic.row(i)] |
          cols[SudokuLogic.col(i)] |
          boxes[SudokuLogic.box(i)];
      final cand = ~used & 0x3FE;
      final n = _bits(cand);
      if (n == 0) return;
      if (n < bestCount) {
        best = i;
        bestMask = cand;
        bestCount = n;
        if (n == 1) break;
      }
    }
    if (best == -1) {
      count++;
      if (keepSolution) solution = List<int>.of(g);
      return;
    }
    final digits = [
      for (var v = 1; v <= 9; v++)
        if (bestMask & (1 << v) != 0) v,
    ];
    if (rng != null) digits.shuffle(rng);
    final r = SudokuLogic.row(best),
        c = SudokuLogic.col(best),
        b = SudokuLogic.box(best);
    for (final v in digits) {
      final bit = 1 << v;
      g[best] = v;
      rows[r] |= bit;
      cols[c] |= bit;
      boxes[b] |= bit;
      _go();
      g[best] = 0;
      rows[r] &= ~bit;
      cols[c] &= ~bit;
      boxes[b] &= ~bit;
      if (count >= limit) return;
    }
  }
}
