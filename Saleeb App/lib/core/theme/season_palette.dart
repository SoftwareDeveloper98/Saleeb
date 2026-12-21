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
