import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oona_panthu/app/core/l10n/locale_provider.dart';
import 'package:oona_panthu/app/core/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:oona_panthu/app/features/sudoku/presentation/pages/sudoku_page.dart';
import 'package:oona_panthu/l10n/app_localizations.dart';

void main() {
  setUpAll(() => AppTheme.useGoogleFonts = false);

  testWidgets('Sudoku page shows 3 lives, free hint and a number pad',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MaterialApp(
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          supportedLocales: [Locale('en')],
          home: SudokuPage(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Play Sudoku'), findsOneWidget);
    expect(find.byIcon(Icons.favorite_rounded), findsNWidgets(3));
    expect(find.text('Free hint'), findsOneWidget);
    for (var d = 1; d <= 9; d++) {
      expect(find.text('$d'), findsWidgets);
    }

    // Selecting a cell and using the free hint switches the button to the
    // "watch ad" hint (no further free hint).
    await tester.tap(find.byType(GestureDetector).at(3));
    await tester.pump();
    await tester.tap(find.text('Free hint'));
    await tester.pump();
    expect(find.text('Hint · watch ad'), findsOneWidget);
  });
}
