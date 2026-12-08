// Pure helpers for the Sudoku daily challenge (no Flutter imports).

/// yyyymmdd for [d] (local date), e.g. 20261201.
int dayKey(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

/// The calendar day before [key].
int previousDayKey(int key) {
  final d = DateTime(key ~/ 10000, key % 10000 ~/ 100, key % 100);
  return dayKey(DateTime(d.year, d.month, d.day - 1));
}

/// Streak after solving the daily on [today].
/// [last] is the day key of the last solved daily (0 = never).
int nextStreak({required int last, required int streak, required int today}) {
  if (last == today) return streak; // already counted today
  if (last == previousDayKey(today)) return streak + 1;
  return 1;
}

/// Streak to show today: a streak ends if yesterday was missed.
int visibleStreak({
  required int last,
  required int streak,
  required int today,
}) {
  if (last == today || last == previousDayKey(today)) return streak;
  return 0;
}
