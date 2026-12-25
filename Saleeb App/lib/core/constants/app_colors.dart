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
  static bool _dark = false;
  static SeasonPalette? _effective;

  /// The light (season) palette before any dark-mode adjustment.
  static SeasonPalette get basePalette => _p;

  /// The palette in use right now (dark-adjusted when dark mode is on).
  static SeasonPalette get palette => _effective ?? _p;

  static bool get isDark => _dark;

  /// Called by the season engine only. The app rebuilds afterwards.
  static void applyPalette(SeasonPalette palette, {bool dark = false}) {
    _p = palette;
    _dark = dark;
    _effective = dark ? SeasonPalette.darkFrom(palette) : palette;
  }

  /// Switches light/dark without changing the season palette.
  static void setDark(bool dark) {
    if (_dark == dark && _effective != null) return;
    applyPalette(_p, dark: dark);
  }

  /// Runs [build] with [base] (optionally darkened) as the active palette and
  /// restores the previous state afterwards. [AppTheme] builds the light and
  /// dark [ThemeData] side by side, so each one must see its own palette.
  static T withPalette<T>(
    SeasonPalette base, {
    required bool dark,
    required T Function() build,
  }) {
    final prevBase = _p;
    final prevDark = _dark;
    final prevEffective = _effective;
    applyPalette(base, dark: dark);
    try {
      return build();
    } finally {
      _p = prevBase;
      _dark = prevDark;
      _effective = prevEffective;
    }
  }

  // Brand accent, coordinated with the electric-violet everyday palette.
  static const purple = Color(0xFF633DD4);

  // Every seasonal getter reads [palette] (the dark-adjusted palette while
  // dark mode is on), so screens built with the shared static tokens follow
  // the mode without being edited one by one.
  static Color get wine => palette.primary; // buttons, headers, active nav
  static Color get wineDark => palette.primaryDark;
  static Color get gold => palette.accent;
  static Color get goldLight => palette.accentLight;
  static Color get goldSoft => palette.accentSoft;

  /// Foreground choices for the brand fills. Custom seasonal palettes can be
  /// light or dark, so choose the strongest available readable color rather
  /// than assuming white text is always legible.
  static Color get onWine => _bestForeground([palette.primary]);
  static Color get onAccent => _bestForeground([palette.accent]);
  static Color get onWineGradient =>
      _bestForeground([palette.primaryLight, palette.primary, palette.primaryDark]);
  static Color get onGoldGradient =>
      _bestForeground([palette.accentGradTop, palette.accentGradBottom]);

  static Color _bestForeground(List<Color> backgrounds) {
    const brandDark = Color(0xFF211A3C);
    final candidates = [white, palette.textDark, brandDark];
    var best = candidates.first;
    var bestContrast = -1.0;
    for (final candidate in candidates) {
      final score = _minimumContrast(candidate, backgrounds);
      if (score > bestContrast) {
        best = candidate;
        bestContrast = score;
      }
    }
    return best;
  }

  static double _minimumContrast(Color foreground, List<Color> backgrounds) =>
      backgrounds
          .map((background) => _contrast(foreground, background))
          .reduce((a, b) => a < b ? a : b);

  static double _contrast(Color a, Color b) {
    final luminances = [a.computeLuminance(), b.computeLuminance()]..sort();
    return (luminances.last + 0.05) / (luminances.first + 0.05);
  }

  // Surfaces
  static Color get cream => palette.background; // splash / logo background
  static Color get ivory => palette.surface;
  static Color get blush => palette.tint;
  static Color get card => palette.card;
  static Color get lavender => palette.lavender;

  // Text
  static Color get textDark =>
      _minimumContrast(palette.textDark, [palette.surface, palette.background]) >= 4.5
          ? palette.textDark
          : _bestForeground([palette.surface, palette.background]);
  static Color get textMuted =>
      _minimumContrast(palette.textMuted, [palette.surface, palette.background]) >= 4.5
          ? palette.textMuted
          : textDark;
  static const white = Color(0xFFFFFFFF);
  static const white70 = Color(0xB3FFFFFF);
  static const white38 = Color(0x62FFFFFF);
  static const white24 = Color(0x3DFFFFFF);
  static const black = Color(0xFF000000);
  static const black87 = Color(0xDD000000);
  static const black54 = Color(0x8A000000);
  static const black45 = Color(0x73000000);
  static const black38 = Color(0x61000000);
  static const black26 = Color(0x42000000);

  // Fixed semantic colours (the same in light and dark, not seasonal).
  static const ink = Color(0xFF1B1B1B);
  static const scrim = Color(0x66000000);
  static const scrimStrong = Color(0xCC000000);
  static const shadow = Color(0x55000000);
  static const goldDeep = Color(0xFFC9A227);
  static const goldSheen = Color(0xFFFFE9A0);
  static const like = Color(0xFF1877F2);
  static const love = Color(0xFFE53958);
  static const angry = Color(0xFFE36A32);
  static const silver = Color(0xFF9AA5B1);
  static const bronze = Color(0xFFB36A2E);
  static const petal = Color(0xFFF8BBD0);
  static const dust = Color(0xFFBDBDBD);

  // Brand logo colours (fixed; the logo never takes a seasonal palette).
  static const brandNavy = Color(0xFF17345B);
  static const brandOchre = Color(0xFFAA6B27);
  static const brandCream = Color(0xFFFFFCF6);
  static const brandAccent = Color(0xFFFFD58A);

  // Fixed dark reading surface for the Bible reader.
  static const readerBg = Color(0xFF15120F);
  static const readerSurface = Color(0xFF211C18);
  static const readerText = Color(0xFFEFE8DD);
  static const readerMuted = Color(0xFFABA194);
  static const readerBorder = Color(0xFF4A4036);
  static const readerAccent = Color(0xFFE8C46A);

  // Status
  static const success = Color(0xFF2E8B3F);
  static const successBg = Color(0xFFDDF4D2);
  static const danger = Color(0xFFC62828);
  static const dangerBg = Color(0xFFFDE0E0);
  static const warning = Color(0xFFE08A00);
  static const warningBg = Color(0xFFFFEBC7);
  static const info = Color(0xFF3F6FB5);
  static const infoBg = Color(0xFFDDE9FA);
  static const teal = Color(0xFF00796B);
  static const slate = Color(0xFF546E7A);
  static const neutral = Color(0xFF757575);

  static LinearGradient get screenGradient => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [palette.screenTop, palette.screenMid, palette.screenBottom],
  );

  static LinearGradient get wineGradient => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [palette.primaryLight, palette.primary, palette.primaryDark],
  );

  static LinearGradient get goldGradient => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [palette.accentGradTop, palette.accentGradBottom],
  );

  static LinearGradient get cardGradient => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [palette.cardTop, palette.cardBottom],
  );
}
