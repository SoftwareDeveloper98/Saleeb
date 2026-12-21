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

  /// The original Saleeb palette (the app's look before seasons existed).
  static const classic = SeasonPalette(
    primary: Color(0xFF7A1650),
    primaryLight: Color(0xFF93205F),
    primaryDark: Color(0xFF5E0F3E),
    accent: Color(0xFFE8B04D),
    accentLight: Color(0xFFFFE9B0),
    accentSoft: Color(0xFFFFF3D6),
    background: Color(0xFFF5F0EA),
    surface: Color(0xFFFFF8F1),
    tint: Color(0xFFF9E3EA),
    card: Color(0xFFFFF6EC),
    lavender: Color(0xFFE8D9E6),
    textDark: Color(0xFF3B0D3A),
    textMuted: Color(0xFF8A6A87),
    screenTop: Color(0xFFFFF6EF),
    screenMid: Color(0xFFFBE9EE),
    screenBottom: Color(0xFFF6DDE8),
    cardTop: Color(0xFFFFFBF6),
    cardBottom: Color(0xFFFCEBDD),
    accentGradTop: Color(0xFFFFF0C2),
    accentGradBottom: Color(0xFFFBD98A),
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
