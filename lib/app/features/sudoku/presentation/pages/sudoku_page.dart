import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../../l10n/app_localizations.dart';
import '../../../../core/ads/rewards.dart';
import '../../../../core/coins/coins.dart';
import '../../../../core/theme/app_theme.dart';
import 'dart:math';

import '../../domain/sudoku_logic.dart';
import '../../domain/sudoku_progress.dart';
import '../../domain/sudoku_progress_notifier.dart';
import '../../../../core/widgets/broadcast_header.dart';

/// Sudoku mini-game.
///
/// Each game gives 3 lives (a wrong number costs one) and 1 free hint.
/// Watching a rewarded ad grants one extra hint or one extra life.
class SudokuPage extends ConsumerStatefulWidget {
  const SudokuPage({super.key});

  @override
  ConsumerState<SudokuPage> createState() => _SudokuPageState();
}

class _SudokuPageState extends ConsumerState<SudokuPage> {
  static const _maxLives = 3;

  SudokuDifficulty _difficulty = SudokuDifficulty.easy;

  /// Today's shared puzzle (same for everyone, one streak day per solve).
  bool _daily = false;
  late SudokuPuzzle _puzzle;
  late List<int> _grid;
  int? _selected;
  int? _wrongCell;
  int _lives = _maxLives;
  bool _freeHintAvailable = true;
  bool _busy = false; // an ad is loading/showing
  bool _gameOverShown = false;

  @override
  void initState() {
    super.initState();
    _newGame();
  }

  void _newGame([SudokuDifficulty? difficulty, bool daily = false]) {
    setState(() {
      _daily = daily || (difficulty == null && _daily);
      if (difficulty != null) _difficulty = difficulty;
      _puzzle = _daily
          ? SudokuLogic.generate(
              SudokuDifficulty.hard,
              random: Random(dayKey(DateTime.now())),
            )
          : SudokuLogic.generate(_difficulty);
      _grid = List<int>.of(_puzzle.puzzle);
      _selected = null;
      _wrongCell = null;
      _lives = _maxLives;
      _freeHintAvailable = true;
      _gameOverShown = false;
    });
  }

  bool _isGiven(int i) => _puzzle.puzzle[i] != 0;
  bool get _solved {
    for (var i = 0; i < SudokuLogic.cells; i++) {
      if (_grid[i] != _puzzle.solution[i]) return false;
    }
    return true;
  }

  int _countOf(int digit) => _grid.where((v) => v == digit).length;

  void _enter(int digit) {
    final i = _selected;
    if (i == null || _isGiven(i) || _lives == 0) return;
    if (_grid[i] == _puzzle.solution[i]) return; // already correct
    if (digit == _puzzle.solution[i]) {
      setState(() {
        _grid[i] = digit;
        _wrongCell = null;
      });
      if (_solved) _showSolved();
    } else {
      setState(() {
        _wrongCell = i;
        _lives--;
      });
      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted && _wrongCell == i) setState(() => _wrongCell = null);
      });
      if (_lives == 0) _showGameOver();
    }
  }

  /// Reveals the selected cell, or the first empty one.
  void _revealHint() {
    var i = _selected;
    if (i == null || _grid[i] == _puzzle.solution[i]) {
      i = List.generate(SudokuLogic.cells, (k) => k).cast<int?>().firstWhere(
        (k) => _grid[k!] != _puzzle.solution[k],
        orElse: () => null,
      );
    }
    if (i == null) return;
    setState(() {
      _grid[i!] = _puzzle.solution[i];
      _selected = i;
    });
    if (_solved) _showSolved();
  }

  Future<void> _onHint() async {
    if (_lives == 0 || _busy) return;
    if (_freeHintAvailable) {
      setState(() => _freeHintAvailable = false);
      _revealHint();
      return;
    }
    if (ref.read(sudokuProgressProvider.notifier).useHint()) {
      _revealHint();
      return;
    }
    if (await _watchAd()) _revealHint();
  }

  Future<void> _onExtraLife() async {
    if (_lives >= _maxLives || _busy) return;
    if (ref.read(sudokuProgressProvider.notifier).useLife()) {
      setState(() => _lives++);
      return;
    }
    if (await _watchAd()) setState(() => _lives++);
  }

  /// Plays a rewarded ad. True when the reward was earned.
  Future<bool> _watchAd() async {
    setState(() => _busy = true);
    final result = await showRewardedAd();
    if (!mounted) return false;
    setState(() => _busy = false);
    if (result == RewardResult.unavailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.adNotAvailable)),
      );
    }
    return result == RewardResult.granted;
  }

  Future<void> _showGameOver() async {
    if (_gameOverShown) return;
    _gameOverShown = true;
    await Future<void>.delayed(const Duration(milliseconds: 650));
    if (!mounted) return;
    final l = AppLocalizations.of(context)!;
    final extra = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(l.sudokuGameOverTitle),
        content: Text(l.sudokuGameOverBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.sudokuNewGame),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.favorite_rounded),
            label: Text(l.sudokuExtraLife),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (extra == true) {
      if (ref.read(sudokuProgressProvider.notifier).useLife() ||
          await _watchAd()) {
        setState(() {
          _lives = 1;
          _gameOverShown = false;
        });
        return;
      }
      _gameOverShown = false;
      if (mounted && _lives == 0) _showGameOver();
    } else {
      _newGame();
    }
  }

  Future<void> _showSolved() async {
    final l = AppLocalizations.of(context)!;
    final notifier = ref.read(sudokuProgressProvider.notifier);
    final wasDaily = _daily;
    final streak = wasDaily ? notifier.completeDaily(DateTime.now()) : 0;
    final reward = wasDaily ? 12 : 5;
    ref.read(coinsProvider.notifier).earn(reward);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.sudokuSolvedTitle),
        content: Text(
          wasDaily ? l.sudokuDailySolvedBody(streak) : l.sudokuSolvedBody,
        ),
        actions: [
          TextButton.icon(
            onPressed: () async {
              Navigator.pop(ctx);
              if (await _watchAd()) notifier.addStash(hints: 2, lives: 1);
            },
            icon: const Icon(Icons.play_circle_outline, size: 18),
            label: Text(l.sudokuBonus),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l.sudokuNewGame),
          ),
        ],
      ),
    );
    if (mounted) _newGame(wasDaily ? _difficulty : null);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      body: SafeArea(
        child: Column(
          children: [
            _Header(
              title: l.sudokuTitle,
              onBack: () => context.pop(),
              onNewGame: () => _newGame(),
              newGameLabel: l.sudokuNewGame,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _dailyRow(l),
                    const SizedBox(height: 12),
                    _difficultyChips(l),
                    const SizedBox(height: 12),
                    _livesRow(l),
                    const SizedBox(height: 12),
                    _board(),
                    const SizedBox(height: 16),
                    _numberPad(),
                    const SizedBox(height: 12),
                    _actions(l),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dailyRow(AppLocalizations l) {
    final p = ref.watch(sudokuProgressProvider);
    final now = DateTime.now();
    return Row(
      children: [
        ChoiceChip(
          avatar: Icon(
            p.dailyDone(now)
                ? Icons.check_circle_rounded
                : Icons.local_fire_department_rounded,
            size: 18,
            color: AppTheme.goldText,
          ),
          label: Text(p.dailyDone(now) ? l.sudokuDailyDone : l.sudokuDaily),
          selected: _daily,
          onSelected: (_) => _newGame(null, true),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            '${l.sudokuStreak(p.currentStreak(now))}'
            '${(p.hints > 0 || p.lives > 0) ? '  ·  ${l.sudokuStash(p.hints, p.lives)}' : ''}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppTheme.muted,
            ),
          ),
        ),
      ],
    );
  }

  Widget _difficultyChips(AppLocalizations l) {
    final labels = {
      SudokuDifficulty.easy: l.sudokuEasy,
      SudokuDifficulty.medium: l.sudokuMedium,
      SudokuDifficulty.hard: l.sudokuHard,
      SudokuDifficulty.extraHard: l.sudokuExtraHard,
      SudokuDifficulty.expert: l.sudokuExpert,
      SudokuDifficulty.extreme: l.sudokuExtreme,
    };
    return Wrap(
      spacing: 8,
      children: [
        for (final d in SudokuDifficulty.values)
          ChoiceChip(
            label: Text(labels[d]!),
            selected: !_daily && _difficulty == d,
            onSelected: (_) {
              _daily = false;
              _newGame(d);
            },
          ),
      ],
    );
  }

  Widget _livesRow(AppLocalizations l) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < _maxLives; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Icon(
              i < _lives
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              color: const Color(0xFFE53935),
              size: 28,
            ),
          ),
        if (_lives < _maxLives)
          TextButton.icon(
            onPressed: _busy ? null : _onExtraLife,
            icon: const Icon(Icons.play_circle_outline, size: 18),
            label: Text(l.sudokuExtraLife),
          ),
      ],
    );
  }

  Widget _board() {
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,
          border: Border.all(color: AppTheme.ink, width: 2.5),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            for (var r = 0; r < 9; r++)
              Expanded(
                child: Row(
                  children: [for (var c = 0; c < 9; c++) _cell(r * 9 + c)],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _cell(int i) {
    final r = SudokuLogic.row(i), c = SudokuLogic.col(i);
    final sel = _selected;
    final value = _grid[i];
    final given = _isGiven(i);
    final isSel = sel == i;
    final related =
        sel != null &&
        !isSel &&
        (SudokuLogic.row(sel) == r ||
            SudokuLogic.col(sel) == c ||
            SudokuLogic.box(sel) == SudokuLogic.box(i));
    final sameNumber = sel != null && value != 0 && _grid[sel] == value;

    Color bg = AppTheme.surface;
    if (related) bg = AppTheme.fill;
    if (sameNumber) bg = AppTheme.lime.withValues(alpha: 0.45);
    if (isSel) bg = AppTheme.lime;
    if (_wrongCell == i) bg = AppTheme.live.withValues(alpha: 0.28);

    final thick = BorderSide(color: AppTheme.ink, width: 1.8);
    final thin = BorderSide(color: AppTheme.lineLight, width: 0.7);

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _selected = i),
        child: Container(
          decoration: BoxDecoration(
            color: bg,
            border: Border(
              right: c == 8 ? BorderSide.none : (c % 3 == 2 ? thick : thin),
              bottom: r == 8 ? BorderSide.none : (r % 3 == 2 ? thick : thin),
            ),
          ),
          alignment: Alignment.center,
          child: value == 0
              ? null
              : FittedBox(
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Text(
                      '$value',
                      style: AppTheme.display(
                        size: 26,
                        weight: given ? FontWeight.w800 : FontWeight.w700,
                        color: given ? AppTheme.ink : AppTheme.primary,
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _numberPad() {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var d = 1; d <= 9; d++)
          SizedBox(
            width: 52,
            height: 52,
            child: FilledButton(
              style: FilledButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(52, 52),
                backgroundColor: AppTheme.surface,
                foregroundColor: AppTheme.ink,
                disabledBackgroundColor: AppTheme.surfaceAlt,
                disabledForegroundColor: AppTheme.muted,
                side: BorderSide(color: AppTheme.lineLight, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _countOf(d) >= 9 ? null : () => _enter(d),
              child: Text('$d', style: AppTheme.display(size: 26)),
            ),
          ),
      ],
    );
  }

  Widget _actions(AppLocalizations l) {
    final stash = ref.watch(sudokuProgressProvider).hints;
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: (_busy || _lives == 0) ? null : _onHint,
        icon: _busy
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Icon(
                _freeHintAvailable || stash > 0
                    ? Icons.lightbulb_outline
                    : Icons.play_circle_outline,
              ),
        label: Text(
          _freeHintAvailable
              ? l.sudokuHintFree
              : (stash > 0 ? l.sudokuHintSaved(stash) : l.sudokuHintAd),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.onBack,
    required this.onNewGame,
    required this.newGameLabel,
  });

  final String title;
  final VoidCallback onBack;
  final VoidCallback onNewGame;
  final String newGameLabel;

  @override
  Widget build(BuildContext context) {
    return BroadcastHeader(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 38),
      child: Row(
        children: [
          GestureDetector(
            onTap: onBack,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.arrow_back_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          IconButton(
            tooltip: newGameLabel,
            onPressed: onNewGame,
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
          ),
        ],
      ),
    );
  }
}
