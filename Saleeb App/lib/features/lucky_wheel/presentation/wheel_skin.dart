import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_models.dart';
import 'package:saleeb_app/features/seasons/domain/season_theme.dart';
import 'package:saleeb_app/features/seasons/presentation/season_cubit.dart';
import 'package:saleeb_app/features/seasons/presentation/season_palette_builder.dart';

/// The wheel's final look: its style + the seasonal effects behind it.
///
/// Three independent things are connected here (never merged):
///  * the app theme (SeasonCubit),
///  * the wheel's visual configuration (this skin),
///  * the prize configuration (untouched by anything in this file).
class WheelSkin {
  const WheelSkin({required this.style, required this.effects, required this.seasonId, required this.explicit, required this.overridden});

  final WheelStyle style;
  final List<ThemeEffect> effects;
  final String? seasonId;

  /// `true` when the wheel defines a skin for that season; `false` when the
  /// look was derived from the season's theme colours (or is the default).
  final bool explicit;

  /// `true` when an admin override (not the automatic season) chose it.
  final bool overridden;
}

/// Picks the look for [wheel]:
/// admin override season -> wheel skin of that season -> colours derived from
/// that season's theme -> the wheel's default style.
WheelSkin resolveSkin(LuckyWheel wheel, SeasonState season, WheelSettings settings) {
  final overrideId = settings.skinOverrideSeasonId;
  final def = overrideId != null ? season.catalog.seasonById(overrideId) : season.season;
  final seasonId = def?.id;
  if (def == null || seasonId == 'regular') {
    return WheelSkin(style: wheel.style, effects: const [], seasonId: seasonId, explicit: false, overridden: overrideId != null);
  }
  final theme = season.catalog.themeFor(def);
  final own = wheel.seasonSkins[seasonId];
  if (own != null) {
    return WheelSkin(style: own, effects: theme.effects, seasonId: seasonId, explicit: true, overridden: overrideId != null);
  }
  final p = paletteOf(theme);
  final derived = wheel.style.copyWith(
    template: 'seasonal',
    segmentColors: [p.primary.toARGB32(), p.accent.toARGB32(), p.primaryLight.toARGB32(), p.accentLight.toARGB32(), p.primaryDark.toARGB32()],
    borderColor: p.accent.toARGB32(),
    centerColor: p.primary.toARGB32(),
    pointerColor: p.accent.toARGB32(),
    backgroundColor: p.background.toARGB32(),
    decorations: [
      for (final d in theme.decorations)
        if (d.kind == 'icon') d.value,
    ],
  );
  return WheelSkin(style: derived, effects: theme.effects, seasonId: seasonId, explicit: false, overridden: overrideId != null);
}

/// Default segment colours when a style defines none.
const defaultSegmentColors = [0xFF7A1650, 0xFFC9A227, 0xFFB5476F, 0xFFE7C873, 0xFF5C0F3D];

/// White or near-black, whichever reads better on [bg] (WCAG-style luminance).
Color readableOn(Color bg, [Color? preferred]) {
  double ratio(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    final hi = la > lb ? la : lb;
    final lo = la > lb ? lb : la;
    return (hi + 0.05) / (lo + 0.05);
  }

  if (preferred != null && ratio(bg, preferred) >= 4.5) return preferred;
  return ratio(bg, AppColors.white) >= ratio(bg, AppColors.ink) ? AppColors.white : AppColors.ink;
}
