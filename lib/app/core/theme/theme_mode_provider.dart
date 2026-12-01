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
