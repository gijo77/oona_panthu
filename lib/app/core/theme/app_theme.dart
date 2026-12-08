import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// VaraLive 2026 "Broadcast" design system.
///
/// Scoreboard-first: Barlow Condensed numerals/headlines, Inter body text,
/// pitch-green headers, an electric-lime action colour, a live-red signal and
/// Onam gold for rewards. Warm paper by day, near-black green by night.
class AppTheme {
  AppTheme._();

  // ── Brand palette ────────────────────────────────────────────────────────
  /// Pitch — darkest green, header start / dark surfaces.
  static const _pitchDefault = Color(0xFF08281A);

  /// User-chosen header colours (null = default green). Set by the app root.
  static Color? customStart;
  static Color? customEnd;

  static Color get pitch => customStart ?? _pitchDefault;

  /// Turf — the main brand green (text, icons, outlines on light surfaces).
  static const _turfLight = Color(0xFF0E7C3A);
  static const _turfDark = Color(0xFF22A65C);

  static Color _withLightness(Color c, {double? min, double? max}) {
    final h = HSLColor.fromColor(c);
    return h
        .withLightness(h.lightness.clamp(min ?? 0.0, max ?? 1.0).toDouble())
        .toColor();
  }

  static Color get _primaryLight =>
      customEnd == null ? _turfLight : _withLightness(customEnd!, max: 0.34);
  static Color get _primaryDark =>
      customEnd == null ? _turfDark : _withLightness(customEnd!, min: 0.5);

  /// Deep turf — header gradient end.
  static const _primaryMidDefault = Color(0xFF0F6B35);
  static Color get primaryMid => customEnd ?? _primaryMidDefault;

  /// Lime — "your move": primary buttons, live highlights, streak pips.
  static const _limeDefault = Color(0xFFB7F34A);
  static const onLime = Color(0xFF0B1F14);

  /// Hue (0-360) of the user's colour, or null for the default green.
  static double? get _hue =>
      customEnd == null ? null : HSLColor.fromColor(customEnd!).hue;

  /// A colour in the picked hue (used to re-tint greens and neutrals).
  static Color _tint(double s, double l) =>
      HSLColor.fromAHSL(1, _hue!, s, l).toColor();

  /// Action colour: lime by default, a bright tone of the picked colour
  /// otherwise.
  static Color get lime => customEnd == null ? _limeDefault : _tint(0.85, 0.62);

  /// Live — recording / defended / destructive signal.
  static const _liveLight = Color(0xFFD12A1F);
  static const _liveDark = Color(0xFFFF7A6E);

  /// Onam gold — rewards, unlocks, ad-powered extras.
  static const accent = Color(0xFFF59E0B);
  static const _goldTextLight = Color(0xFF8A5A00);
  static const _goldTintLight = Color(0xFFFFE7A0);

  // ── Light surfaces ───────────────────────────────────────────────────────
  static const _inkLightDefault = Color(0xFF0B1F14);
  static const _mutedLightDefault = Color(0xFF526157);
  static const _bgLight = Color(0xFFF2EFE6); // warm paper
  static const _surfaceLight = Colors.white;
  static const _surfaceAltLight = Color(0xFFE8E4D6);
  static const _lineLightDefault = Color(0x210B1F14);
  static const _fillLightDefault = Color(0xFFF3F0E6);

  // ── Dark surfaces ────────────────────────────────────────────────────────
  static Color get bgDark =>
      _hue == null ? const Color(0xFF07120C) : _tint(0.35, 0.05);
  static Color get surfaceDark =>
      _hue == null ? const Color(0xFF0F2018) : _tint(0.30, 0.09);
  static Color get surfaceAltDark =>
      _hue == null ? const Color(0xFF17302A) : _tint(0.28, 0.14);
  static Color get inkDark =>
      _hue == null ? const Color(0xFFEAF4EC) : _tint(0.25, 0.94);
  static Color get mutedDark =>
      _hue == null ? const Color(0xFF94AA9C) : _tint(0.14, 0.64);
  static Color get brandDark => customEnd == null
      ? const Color(0xFF3DDC84)
      : _withLightness(customEnd!, min: 0.58);
  static Color get limeDark =>
      customEnd == null ? const Color(0xFFC6FF55) : _tint(0.9, 0.68);
  static Color get _lineDark => _hue == null
      ? const Color(0x24EAF4EC)
      : _tint(0.25, 0.94).withValues(alpha: 0.14);
  static Color get _fillDark =>
      _hue == null ? const Color(0xFF142A20) : _tint(0.30, 0.11);
  static const _goldTextDark = Color(0xFFFFC53D);
  static const _goldTintDark = Color(0xFF3A2E0B);

  // ── Mode-aware palette ───────────────────────────────────────────────────
  /// True while the app is in dark mode. Set by the app root before it
  /// builds; the getters below read it, so screens that use them follow the
  /// theme without needing a BuildContext (and keep working in const-free
  /// widget code).
  static bool isDark = false;

  static Color get primary => isDark ? _primaryDark : _primaryLight;
  static Color get live => isDark ? _liveDark : _liveLight;
  static Color get goldText => isDark ? _goldTextDark : _goldTextLight;
  static Color get goldTint => isDark ? _goldTintDark : _goldTintLight;
  static Color get _inkLight =>
      _hue == null ? _inkLightDefault : _tint(0.45, 0.08);
  static Color get _mutedLight =>
      _hue == null ? _mutedLightDefault : _tint(0.12, 0.36);
  static Color get _lineLight => _hue == null
      ? _lineLightDefault
      : _tint(0.45, 0.08).withValues(alpha: 0.13);
  static Color get _fillLight =>
      _hue == null ? _fillLightDefault : const Color(0xFFF3F0E6);

  static Color get ink => isDark ? inkDark : _inkLight;
  static Color get muted => isDark ? mutedDark : _mutedLight;
  static Color get bgLight => isDark ? bgDark : _bgLight;
  static Color get surface => isDark ? surfaceDark : _surfaceLight;
  static Color get surfaceAlt => isDark ? surfaceAltDark : _surfaceAltLight;
  static Color get lineLight => isDark ? _lineDark : _lineLight;

  /// Subtle fill for inputs, chips and tracks (between surface and alt).
  static Color get fill => isDark ? _fillDark : _fillLight;

  /// Faint icons, disabled and placeholder tints.
  static Color get faint {
    if (_hue != null) return isDark ? _tint(0.12, 0.42) : _tint(0.12, 0.72);
    return isDark ? const Color(0xFF5F7A6B) : const Color(0xFFB0C0B0);
  }

  /// Soft red background for error / destructive banners.
  static Color get dangerTint =>
      isDark ? const Color(0xFF3A1B18) : const Color(0xFFFFEBEB);

  static LinearGradient get headerGradient => LinearGradient(
    colors: [pitch, primaryMid],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Set to false in tests so no font is fetched from the network.
  @visibleForTesting
  static bool useGoogleFonts = true;

  /// Condensed display style for scoreboards, titles and big numerals.
  static TextStyle display({
    double size = 28,
    Color? color,
    FontWeight weight = FontWeight.w800,
  }) => !useGoogleFonts
      ? TextStyle(
          fontSize: size,
          fontWeight: weight,
          color: color,
          letterSpacing: 0.3,
          height: 1.05,
        )
      : GoogleFonts.barlowCondensed(
          fontSize: size,
          fontWeight: weight,
          color: color,
          letterSpacing: 0.3,
          height: 1.05,
        );

  static TextTheme _textTheme(Brightness brightness) {
    final base = brightness == Brightness.dark
        ? ThemeData.dark().textTheme
        : ThemeData.light().textTheme;
    final ink = brightness == Brightness.dark ? inkDark : _inkLight;
    final body = GoogleFonts.interTextTheme(
      base,
    ).apply(bodyColor: ink, displayColor: ink);
    TextStyle? cond(TextStyle? s) => s == null
        ? null
        : GoogleFonts.barlowCondensed(
            textStyle: s,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.3,
          );
    return body.copyWith(
      displayLarge: cond(body.displayLarge),
      displayMedium: cond(body.displayMedium),
      displaySmall: cond(body.displaySmall),
      headlineLarge: cond(body.headlineLarge),
      headlineMedium: cond(body.headlineMedium),
      headlineSmall: cond(body.headlineSmall),
    );
  }

  static ThemeData get light => _build(Brightness.light);

  /// Dark mode. Defined and ready; enable with `themeMode` once screens
  /// stop hard-coding light colours.
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness b) {
    final dark = b == Brightness.dark;
    final brand = dark ? brandDark : _primaryLight;
    final action = dark ? limeDark : lime;
    final bg = dark ? bgDark : _bgLight;
    final card = dark ? surfaceDark : _surfaceLight;
    final fieldFill = dark ? surfaceAltDark : const Color(0xFFEAE6D8);
    final textTheme = _textTheme(b);

    final scheme = ColorScheme.fromSeed(
      seedColor: customEnd ?? _turfLight,
      brightness: b,
      primary: brand,
      onPrimary: dark ? bgDark : Colors.white,
      secondary: action,
      onSecondary: onLime,
      tertiary: accent,
      surface: card,
      onSurface: dark ? inkDark : _inkLight,
      error: dark ? _liveDark : _liveLight,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: brand,
        titleTextStyle: GoogleFonts.barlowCondensed(
          color: brand,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: dark ? _lineDark : _lineLight),
        ),
        margin: EdgeInsets.zero,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        side: BorderSide(color: dark ? _lineDark : _lineLight),
        selectedColor: action,
        labelStyle: TextStyle(
          fontWeight: FontWeight.w700,
          color: dark ? inkDark : _inkLight,
        ),
        secondaryLabelStyle: const TextStyle(
          fontWeight: FontWeight.w700,
          color: onLime,
        ),
      ),
      // Primary action = lime with dark ink text (broadcast "go" colour).
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: action,
          foregroundColor: onLime,
          minimumSize: const Size(double.infinity, 54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: dark ? inkDark : _inkLight,
          side: BorderSide(
            color: dark ? const Color(0x38EAF4EC) : const Color(0x330B1F14),
            width: 1.5,
          ),
          minimumSize: const Size(double.infinity, 54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: fieldFill,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: brand, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.error, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.error, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        labelStyle: TextStyle(color: dark ? mutedDark : _mutedLight),
        prefixIconColor: dark ? mutedDark : _mutedLight,
      ),
    );
  }
}
