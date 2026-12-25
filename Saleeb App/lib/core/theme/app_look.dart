import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/theme/app_design.dart';
import 'package:saleeb_app/features/seasons/domain/season_theme.dart';

/// Extra visual tokens shared by every screen: soft card borders, lighter
/// shadows and the active dark/light state. Registered as a theme extension so
/// widgets can read them with [SaleebLook.of] and the app can animate between
/// light and dark.
@immutable
class SaleebLook extends ThemeExtension<SaleebLook> {
  const SaleebLook({
    required this.cardRadius,
    required this.controlRadius,
    required this.heroRadius,
    required this.cardBorder,
    required this.cardShadow,
    required this.controlFill,
    required this.controlBorder,
    required this.isDark,
    this.cardStyle = ThemeShape.rounded,
    this.headerStyle = ThemeShape.gradient,
    this.headerImage,
  });

  final double cardRadius;
  final double controlRadius;
  final double heroRadius;
  final Color cardBorder;
  final List<BoxShadow> cardShadow;
  final Color controlFill;
  final Color controlBorder;
  final bool isDark;

  /// Card surface style from the active season theme: rounded | sharp | glass | paper.
  final String cardStyle;

  /// Header style from the active season theme: solid | gradient | image | glass.
  final String headerStyle;

  /// Optional art behind an `image` header (the season's `bannerImage`).
  final String? headerImage;

  static double radiusFor(String cardStyle) => switch (cardStyle) {
    ThemeShape.sharp => 12,
    ThemeShape.glass => 24,
    ThemeShape.paper => 14,
    _ => AppRadii.card,
  };

  factory SaleebLook.ofPalette({required bool dark, ThemeShape shape = ThemeShape.classic}) {
    final cardRadius = radiusFor(shape.card);
    final isGlass = shape.card == ThemeShape.glass;
    final isPaper = shape.card == ThemeShape.paper;
    final isSharp = shape.card == ThemeShape.sharp;
    final border = switch (shape.card) {
      ThemeShape.glass => AppColors.white.withValues(alpha: dark ? 0.22 : 0.60),
      ThemeShape.paper => AppColors.wine.withValues(alpha: dark ? 0.16 : 0.14),
      ThemeShape.sharp => AppColors.wine.withValues(alpha: dark ? 0.12 : 0.10),
      _ => dark
          ? AppColors.white.withValues(alpha: 0.08)
          : AppColors.wine.withValues(alpha: 0.06),
    };
    final shadow = isPaper
        ? AppColors.black.withValues(alpha: dark ? 0.14 : 0.05)
        : isGlass
        ? AppColors.black.withValues(alpha: dark ? 0.22 : 0.07)
        : dark
        ? AppColors.black.withValues(alpha: 0.35)
        : AppColors.wine.withValues(alpha: 0.08);
    return SaleebLook(
      cardRadius: cardRadius,
      controlRadius: shape.card == ThemeShape.sharp ? 10 : AppRadii.control,
      heroRadius: shape.card == ThemeShape.sharp ? 18 : AppRadii.hero,
      cardBorder: border,
      cardShadow: [
        BoxShadow(
          color: shadow,
          blurRadius: isPaper ? 5 : (isGlass ? 18 : (isSharp ? 8 : (dark ? 20 : 14))),
          offset: Offset(0, isPaper ? 2 : (isSharp ? 2 : 6)),
        ),
      ],
      controlFill: dark
          ? AppColors.white.withValues(alpha: 0.06)
          : AppColors.wine.withValues(alpha: 0.05),
      controlBorder: dark
          ? AppColors.white.withValues(alpha: 0.12)
          : AppColors.wine.withValues(alpha: 0.10),
      isDark: dark,
      cardStyle: shape.card,
      headerStyle: shape.header,
    );
  }

  static SaleebLook of(BuildContext context) =>
      Theme.of(context).extension<SaleebLook>() ?? SaleebLook.ofPalette(dark: AppColors.isDark);

  @override
  SaleebLook copyWith({
    double? cardRadius,
    double? controlRadius,
    double? heroRadius,
    Color? cardBorder,
    List<BoxShadow>? cardShadow,
    Color? controlFill,
    Color? controlBorder,
    bool? isDark,
    String? cardStyle,
    String? headerStyle,
    String? headerImage,
    bool clearHeaderImage = false,
  }) => SaleebLook(
    cardRadius: cardRadius ?? this.cardRadius,
    controlRadius: controlRadius ?? this.controlRadius,
    heroRadius: heroRadius ?? this.heroRadius,
    cardBorder: cardBorder ?? this.cardBorder,
    cardShadow: cardShadow ?? this.cardShadow,
    controlFill: controlFill ?? this.controlFill,
    controlBorder: controlBorder ?? this.controlBorder,
    isDark: isDark ?? this.isDark,
    cardStyle: cardStyle ?? this.cardStyle,
    headerStyle: headerStyle ?? this.headerStyle,
    headerImage: clearHeaderImage ? null : (headerImage ?? this.headerImage),
  );

  @override
  SaleebLook lerp(covariant SaleebLook? other, double t) {
    if (other == null) return this;
    return SaleebLook(
      cardRadius: lerpDouble(cardRadius, other.cardRadius, t) ?? cardRadius,
      controlRadius: lerpDouble(controlRadius, other.controlRadius, t) ?? controlRadius,
      heroRadius: lerpDouble(heroRadius, other.heroRadius, t) ?? heroRadius,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t) ?? cardBorder,
      cardShadow: BoxShadow.lerpList(cardShadow, other.cardShadow, t) ?? cardShadow,
      controlFill: Color.lerp(controlFill, other.controlFill, t) ?? controlFill,
      controlBorder: Color.lerp(controlBorder, other.controlBorder, t) ?? controlBorder,
      isDark: t < 0.5 ? isDark : other.isDark,
      cardStyle: t < 0.5 ? cardStyle : other.cardStyle,
      headerStyle: t < 0.5 ? headerStyle : other.headerStyle,
      headerImage: t < 0.5 ? headerImage : other.headerImage,
    );
  }
}
