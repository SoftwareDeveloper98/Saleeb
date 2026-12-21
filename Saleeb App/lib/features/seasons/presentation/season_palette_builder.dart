import 'package:flutter/material.dart';
import 'package:saleeb_app/core/theme/season_palette.dart';
import 'package:saleeb_app/features/seasons/domain/season_theme.dart';

/// Turns a theme's colour slots into a [SeasonPalette]; a missing slot uses
/// the classic colour, so a half-finished custom theme still renders.
SeasonPalette paletteOf(SeasonTheme theme) {
  const c = SeasonPalette.classic;
  Color pick(String key, Color fallback) {
    final v = theme.palette[key];
    return v == null ? fallback : Color(v);
  }

  return SeasonPalette(
    primary: pick('primary', c.primary),
    primaryLight: pick('primaryLight', c.primaryLight),
    primaryDark: pick('primaryDark', c.primaryDark),
    accent: pick('accent', c.accent),
    accentLight: pick('accentLight', c.accentLight),
    accentSoft: pick('accentSoft', c.accentSoft),
    background: pick('background', c.background),
    surface: pick('surface', c.surface),
    tint: pick('tint', c.tint),
    card: pick('card', c.card),
    lavender: pick('lavender', c.lavender),
    textDark: pick('textDark', c.textDark),
    textMuted: pick('textMuted', c.textMuted),
    screenTop: pick('screenTop', c.screenTop),
    screenMid: pick('screenMid', c.screenMid),
    screenBottom: pick('screenBottom', c.screenBottom),
    cardTop: pick('cardTop', c.cardTop),
    cardBottom: pick('cardBottom', c.cardBottom),
    accentGradTop: pick('accentGradTop', c.accentGradTop),
    accentGradBottom: pick('accentGradBottom', c.accentGradBottom),
  );
}
