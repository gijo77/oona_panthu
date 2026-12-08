import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../l10n/app_localizations.dart';
import 'core/l10n/locale_provider.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode_provider.dart';

final goRouterProvider = Provider<GoRouter>((ref) => createAppRouter());

class OonaPanthuApp extends ConsumerWidget {
  const OonaPanthuApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(goRouterProvider);
    final locale = ref.watch(localeNotifierProvider);
    final dark = ref.watch(darkModeProvider);
    final colors = ref.watch(themeColorsProvider);
    // Palette getters read this; set it before any screen builds.
    AppTheme.isDark = dark;
    AppTheme.customStart = colors?.start;
    AppTheme.customEnd = colors?.end;
    return KeyedSubtree(
      // Rebuild the whole tree when the mode flips so every screen re-reads
      // the palette.
      key: ValueKey((dark, colors?.start, colors?.end)),
      child: _buildApp(router, locale, dark),
    );
  }

  Widget _buildApp(GoRouter router, Locale locale, bool dark) {
    return MaterialApp.router(
      title: 'ஓணப்பந்து',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      routerConfig: router,
      locale: locale,
      supportedLocales: const [
        Locale('en'),
        Locale('ta'),
        Locale('ml'),
      ],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
