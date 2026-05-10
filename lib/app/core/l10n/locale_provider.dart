import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _kLocaleKey = 'app_locale';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('Initialize via ProviderScope overrides');
});

final localeNotifierProvider =
    StateNotifierProvider<LocaleNotifier, Locale>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return LocaleNotifier(prefs);
});

class LocaleNotifier extends StateNotifier<Locale> {
  LocaleNotifier(this._prefs)
      : super(Locale(_prefs.getString(_kLocaleKey) ?? 'en'));

  final SharedPreferences _prefs;

  void setLocale(Locale locale) {
    state = locale;
    _prefs.setString(_kLocaleKey, locale.languageCode);
  }
}

/// All supported locales with display info.
const supportedLocalesMeta = [
  (locale: Locale('en'), label: 'English', native: 'English', flag: '🇬🇧'),
  (locale: Locale('ta'), label: 'Tamil', native: 'தமிழ்', flag: '🇮🇳'),
  (locale: Locale('ml'), label: 'Malayalam', native: 'മലയാളം', flag: '🇮🇳'),
];
