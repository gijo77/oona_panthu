import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oona_panthu/app/core/theme/app_theme.dart';
import 'package:oona_panthu/app/core/widgets/broadcast_header.dart';

/// WCAG contrast ratio between two colours.
double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  // Note: AppTheme.light/dark are not built here — they load Google Fonts,
  // which would hit the network from a unit test.
  test('Broadcast palette meets text contrast targets', () {
    // Light: body text, muted text and brand green on the paper/cards.
    expect(contrast(AppTheme.ink, AppTheme.bgLight), greaterThan(7));
    expect(contrast(AppTheme.muted, AppTheme.bgLight), greaterThan(4.5));
    expect(contrast(AppTheme.muted, AppTheme.surface), greaterThan(4.5));
    expect(contrast(AppTheme.primary, AppTheme.surface), greaterThan(4.5));
    expect(contrast(Colors.white, AppTheme.primary), greaterThan(4.5));
    // Lime buttons carry dark ink text.
    expect(contrast(AppTheme.onLime, AppTheme.lime), greaterThan(7));
    // Live-red signal on white, and gold text on its tint.
    expect(contrast(AppTheme.live, AppTheme.surface), greaterThan(4.5));
    expect(contrast(AppTheme.goldText, AppTheme.goldTint), greaterThan(4.5));
    // Dark mode.
    expect(contrast(AppTheme.inkDark, AppTheme.bgDark), greaterThan(7));
    expect(contrast(AppTheme.mutedDark, AppTheme.surfaceDark),
        greaterThan(4.5));
    expect(contrast(AppTheme.brandDark, AppTheme.surfaceDark),
        greaterThan(4.5));
  });

  testWidgets('BroadcastHeader lays out its child at full width',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              BroadcastHeader(child: SizedBox(height: 40, key: Key('inner'))),
            ],
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('inner')), findsOneWidget);
    final size = tester.getSize(find.byType(BroadcastHeader));
    expect(size.width, 800);
    expect(size.height, 24 + 40 + 44); // default padding + child
  });
}
