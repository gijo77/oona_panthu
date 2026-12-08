import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oona_panthu/app/core/l10n/locale_provider.dart';
import 'package:oona_panthu/app/core/theme/app_theme.dart';
import 'package:oona_panthu/app/core/theme/theme_color_sheet.dart';
import 'package:oona_panthu/app/core/theme/theme_mode_provider.dart';
import 'package:oona_panthu/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => AppTheme.useGoogleFonts = false);
  tearDown(() {
    AppTheme.customStart = null;
    AppTheme.customEnd = null;
  });

  test('custom colours persist and reset', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    final n = ThemeColorsNotifier(p);
    expect(n.state, isNull);
    n.set(const Color(0xFF0B1F4A), const Color(0xFF1E56B8));
    expect(ThemeColorsNotifier(p).state?.end, const Color(0xFF1E56B8));
    n.reset();
    expect(ThemeColorsNotifier(p).state, isNull);
  });

  test('palette follows custom end colour with readable primary', () {
    AppTheme.customStart = const Color(0xFF4A0E14);
    AppTheme.customEnd = const Color(0xFFFFE066); // very light yellow
    AppTheme.isDark = false;
    expect(AppTheme.primaryMid, const Color(0xFFFFE066));
    expect(HSLColor.fromColor(AppTheme.primary).lightness, lessThanOrEqualTo(0.34));
  });

  testWidgets('applying colours needs an ad (button says so)',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    await tester.pumpWidget(ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(p)],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (c) => TextButton(
              onPressed: () => showThemeColorSheet(c), child: const Text('go')),
        ),
      ),
    ));
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.text('Watch ad to apply colours'), findsOneWidget);
  });

  test('every green token follows the picked colour (blue)', () {
    AppTheme.customStart = const Color(0xFF0B1F4A);
    AppTheme.customEnd = const Color(0xFF1E56B8); // hue ~ 218
    double hue(Color c) => HSLColor.fromColor(c).hue;
    for (final dark in [false, true]) {
      AppTheme.isDark = dark;
      for (final c in [
        AppTheme.primary,
        AppTheme.lime,
        AppTheme.ink,
        AppTheme.muted,
        AppTheme.faint,
        AppTheme.pitch,
        AppTheme.primaryMid,
        if (dark) ...[AppTheme.bgLight, AppTheme.surface, AppTheme.fill],
      ]) {
        expect(hue(c), inInclusiveRange(200, 235), reason: '$c dark=$dark');
      }
    }
    AppTheme.isDark = false;
  });
}
