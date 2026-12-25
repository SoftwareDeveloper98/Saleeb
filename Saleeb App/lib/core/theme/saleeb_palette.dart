import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/theme/season_palette.dart';

/// The active season palette exposed through the Theme.
///
/// Widgets read season colours from here (`context.palette`) instead of the
/// shared static [AppColors.palette], so colours follow the ThemeData that is
/// active in the widget tree (light, dark, or a preview theme).
@immutable
class SaleebPalette extends ThemeExtension<SaleebPalette> {
  const SaleebPalette({required this.palette, required this.isDark});

  final SeasonPalette palette;
  final bool isDark;

  static SaleebPalette of(BuildContext context) =>
      Theme.of(context).extension<SaleebPalette>() ??
      SaleebPalette(palette: AppColors.palette, isDark: AppColors.isDark);

  Color get primary => palette.primary;
  Color get primaryLight => palette.primaryLight;
  Color get primaryDark => palette.primaryDark;
  Color get accent => palette.accent;
  Color get accentLight => palette.accentLight;
  Color get accentSoft => palette.accentSoft;
  Color get accentGradTop => palette.accentGradTop;
  Color get accentGradBottom => palette.accentGradBottom;
  Color get background => palette.background;
  Color get surface => palette.surface;
  Color get card => palette.card;
  Color get tint => palette.tint;
  Color get lavender => palette.lavender;
  Color get textDark => palette.textDark;
  Color get textMuted => palette.textMuted;

  @override
  SaleebPalette copyWith({SeasonPalette? palette, bool? isDark}) => SaleebPalette(
    palette: palette ?? this.palette,
    isDark: isDark ?? this.isDark,
  );

  @override
  SaleebPalette lerp(covariant SaleebPalette? other, double t) {
    if (other == null) return this;
    return SaleebPalette(
      palette: SeasonPalette.lerp(palette, other.palette, t),
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

extension SaleebPaletteContext on BuildContext {
  /// The season palette of the active Theme.
  SaleebPalette get palette => SaleebPalette.of(this);
}
