import 'dart:ui' show Color;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/locale_provider.dart';

const _kDarkKey = 'dark_mode_beta';

/// Whether the user opted in to dark mode (beta). Off by default and saved
/// on the device.
final darkModeProvider = StateNotifierProvider<DarkModeNotifier, bool>((ref) {
  return DarkModeNotifier(ref.watch(sharedPreferencesProvider));
});

class DarkModeNotifier extends StateNotifier<bool> {
  DarkModeNotifier(this._prefs) : super(_prefs.getBool(_kDarkKey) ?? false);

  final SharedPreferences _prefs;

  void toggle() => set(!state);

  void set(bool dark) {
    state = dark;
    _prefs.setBool(_kDarkKey, dark);
  }
}

const _kThemeStart = 'theme_color_start';
const _kThemeEnd = 'theme_color_end';

/// Custom header colours (start, end). Null = the default green.
typedef ThemeColors = ({Color start, Color end});

final themeColorsProvider =
    StateNotifierProvider<ThemeColorsNotifier, ThemeColors?>((ref) {
      return ThemeColorsNotifier(ref.watch(sharedPreferencesProvider));
    });

class ThemeColorsNotifier extends StateNotifier<ThemeColors?> {
  ThemeColorsNotifier(this._prefs) : super(_load(_prefs));

  final SharedPreferences _prefs;

  static ThemeColors? _load(SharedPreferences p) {
    final a = p.getInt(_kThemeStart), b = p.getInt(_kThemeEnd);
    if (a == null || b == null) return null;
    return (start: Color(a), end: Color(b));
  }

  void set(Color start, Color end) {
    state = (start: start, end: end);
    _prefs.setInt(_kThemeStart, start.toARGB32());
    _prefs.setInt(_kThemeEnd, end.toARGB32());
  }

  void reset() {
    state = null;
    _prefs.remove(_kThemeStart);
    _prefs.remove(_kThemeEnd);
  }
}
