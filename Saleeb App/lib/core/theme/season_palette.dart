import 'package:flutter/material.dart';

/// The colours every screen draws from. [classic] is the permanent Saleeb
/// look; liturgical seasons swap in other palettes through `AppColors`.
///
/// Status colours (success / danger / warning / info), white and the logo
/// purple are intentionally NOT part of the palette: they carry meaning or
/// brand identity and never change with the season.
class SeasonPalette {
  const SeasonPalette({
    required this.primary,
    required this.primaryLight,
    required this.primaryDark,
    required this.accent,
    required this.accentLight,
    required this.accentSoft,
    required this.background,
    required this.surface,
    required this.tint,
    required this.card,
    required this.lavender,
    required this.textDark,
    required this.textMuted,
    required this.screenTop,
    required this.screenMid,
    required this.screenBottom,
    required this.cardTop,
    required this.cardBottom,
    required this.accentGradTop,
    required this.accentGradBottom,
  });

  final Color primary; // was "wine": buttons, headers, active nav
  final Color primaryLight; // top of the header gradient
  final Color primaryDark;
  final Color accent; // was "gold"
  final Color accentLight;
  final Color accentSoft;
  final Color background; // was "cream"
  final Color surface; // was "ivory"
  final Color tint; // was "blush"
  final Color card;
  final Color lavender;
  final Color textDark;
  final Color textMuted;
  final Color screenTop;
  final Color screenMid;
  final Color screenBottom;
  final Color cardTop;
  final Color cardBottom;
  final Color accentGradTop;
  final Color accentGradBottom;

  /// The vibrant everyday palette: electric violet, pop coral and soft lilac.
  /// Seasonal themes can still replace these tokens without changing screens.
  static const classic = SeasonPalette(
    primary: Color(0xFF6046F5),
    primaryLight: Color(0xFF745DF6),
    primaryDark: Color(0xFF3E2DBB),
    accent: Color(0xFFC8336D),
    accentLight: Color(0xFFFF8EAD),
    accentSoft: Color(0xFFFFE6EF),
    background: Color(0xFFF5F3FF),
    surface: Color(0xFFFFFFFF),
    tint: Color(0xFFEEEAFE),
    card: Color(0xFFFFFFFF),
    lavender: Color(0xFFE2DDFF),
    textDark: Color(0xFF211A3C),
    textMuted: Color(0xFF706A89),
    screenTop: Color(0xFFF8F7FF),
    screenMid: Color(0xFFF0EDFF),
    screenBottom: Color(0xFFFFF0F5),
    cardTop: Color(0xFFFFFFFF),
    cardBottom: Color(0xFFF7F5FF),
    accentGradTop: Color(0xFFFFF0C2),
    accentGradBottom: Color(0xFFFFD36E),
  );

  /// A dark version of any season palette. It keeps the season's hue but
  /// moves surfaces to deep ink tones, lifts text to soft white and keeps the
  /// brand colours readable on dark surfaces.
  static SeasonPalette darkFrom(SeasonPalette p) {
    const ink = Color(0xFF100E1C);
    Color mix(Color c, double amount) => Color.lerp(ink, c, amount) ?? ink;
    Color lift(Color c, double minLightness, {double maxSaturation = 1.0}) {
      final hsl = HSLColor.fromColor(c);
      final l = hsl.lightness < minLightness ? minLightness : hsl.lightness;
      final s = hsl.saturation > maxSaturation ? maxSaturation : hsl.saturation;
      return hsl.withLightness(l).withSaturation(s).toColor();
    }

    final card = mix(p.card, 0.11);
    return SeasonPalette(
      primary: lift(p.primary, 0.62, maxSaturation: 0.85),
      primaryLight: lift(p.primaryLight, 0.72, maxSaturation: 0.85),
      primaryDark: lift(p.primaryDark, 0.50, maxSaturation: 0.85),
      accent: lift(p.accent, 0.64, maxSaturation: 0.80),
      accentLight: lift(p.accentLight, 0.74, maxSaturation: 0.80),
      accentSoft: mix(p.accentSoft, 0.16),
      background: mix(p.background, 0.04),
      surface: mix(p.surface, 0.09),
      tint: mix(p.tint, 0.15),
      card: card,
      lavender: mix(p.lavender, 0.20),
      textDark: Color.lerp(p.textDark, const Color(0xFFFFFFFF), 0.90) ?? const Color(0xFFFFFFFF),
      textMuted: Color.lerp(p.textMuted, const Color(0xFFFFFFFF), 0.62) ?? const Color(0xB3FFFFFF),
      screenTop: mix(p.screenTop, 0.05),
      screenMid: mix(p.screenMid, 0.03),
      screenBottom: mix(p.screenBottom, 0.05),
      cardTop: card,
      cardBottom: Color.lerp(card, p.primary, 0.08) ?? card,
      accentGradTop: lift(p.accentGradTop, 0.66, maxSaturation: 0.85),
      accentGradBottom: lift(p.accentGradBottom, 0.58, maxSaturation: 0.85),
    );
  }

  /// Blends two palettes colour by colour (used while the app animates
  /// between themes).
  static SeasonPalette lerp(SeasonPalette a, SeasonPalette b, double t) {
    Color c(Color x, Color y) => Color.lerp(x, y, t) ?? x;
    return SeasonPalette(
      primary: c(a.primary, b.primary),
      primaryLight: c(a.primaryLight, b.primaryLight),
      primaryDark: c(a.primaryDark, b.primaryDark),
      accent: c(a.accent, b.accent),
      accentLight: c(a.accentLight, b.accentLight),
      accentSoft: c(a.accentSoft, b.accentSoft),
      background: c(a.background, b.background),
      surface: c(a.surface, b.surface),
      tint: c(a.tint, b.tint),
      card: c(a.card, b.card),
      lavender: c(a.lavender, b.lavender),
      textDark: c(a.textDark, b.textDark),
      textMuted: c(a.textMuted, b.textMuted),
      screenTop: c(a.screenTop, b.screenTop),
      screenMid: c(a.screenMid, b.screenMid),
      screenBottom: c(a.screenBottom, b.screenBottom),
      cardTop: c(a.cardTop, b.cardTop),
      cardBottom: c(a.cardBottom, b.cardBottom),
      accentGradTop: c(a.accentGradTop, b.accentGradTop),
      accentGradBottom: c(a.accentGradBottom, b.accentGradBottom),
    );
  }

  /// Stable identity used to decide whether the UI must rebuild.
  @override
  bool operator ==(Object other) => other is SeasonPalette && other._values.toString() == _values.toString();

  @override
  int get hashCode => Object.hashAll(_values.map((c) => c.toARGB32()));

  List<Color> get _values => [
    primary, primaryLight, primaryDark, accent, accentLight, accentSoft, background, surface, tint, card,
    lavender, textDark, textMuted, screenTop, screenMid, screenBottom, cardTop, cardBottom, accentGradTop,
    accentGradBottom,
  ];
}
