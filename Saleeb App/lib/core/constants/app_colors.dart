import 'package:flutter/material.dart';
import 'package:saleeb_app/core/theme/season_palette.dart';

/// Palette sampled from the Saleeb reference screens.
///
/// The seasonal colours are read from the active [SeasonPalette] (switched by
/// the liturgical-season engine through [applyPalette]); the names keep their
/// original meaning (`wine` = primary, `gold` = accent, `cream` = background…)
/// so every screen follows the season without being edited. Brand purple,
/// white and the status colours never change.
abstract final class AppColors {
  static SeasonPalette _p = SeasonPalette.classic;

  static SeasonPalette get palette => _p;

  /// Called by the season engine only. The app rebuilds afterwards.
  static void applyPalette(SeasonPalette palette) => _p = palette;

  // Brand accent, coordinated with the electric-violet everyday palette.
  static const purple = Color(0xFF633DD4);
  static Color get wine => _p.primary; // buttons, headers, active nav
  static Color get wineDark => _p.primaryDark;
  static Color get gold => _p.accent;
  static Color get goldLight => _p.accentLight;
  static Color get goldSoft => _p.accentSoft;

  // Surfaces
  static Color get cream => _p.background; // splash / logo background
  static Color get ivory => _p.surface;
  static Color get blush => _p.tint;
  static Color get card => _p.card;
  static Color get lavender => _p.lavender;

  // Text
  static Color get textDark => _p.textDark;
  static Color get textMuted => _p.textMuted;
  static const white = Color(0xFFFFFFFF);

  // Status
  static const success = Color(0xFF2E8B3F);
  static const successBg = Color(0xFFDDF4D2);
  static const danger = Color(0xFFC62828);
  static const dangerBg = Color(0xFFFDE0E0);
  static const warning = Color(0xFFE08A00);
  static const warningBg = Color(0xFFFFEBC7);
  static const info = Color(0xFF3F6FB5);
  static const infoBg = Color(0xFFDDE9FA);

  static LinearGradient get screenGradient => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [_p.screenTop, _p.screenMid, _p.screenBottom],
  );

  static LinearGradient get wineGradient => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [_p.primaryLight, _p.primary, _p.primaryDark],
  );

  static LinearGradient get goldGradient => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [_p.accentGradTop, _p.accentGradBottom],
  );

  static LinearGradient get cardGradient => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [_p.cardTop, _p.cardBottom],
  );
}
