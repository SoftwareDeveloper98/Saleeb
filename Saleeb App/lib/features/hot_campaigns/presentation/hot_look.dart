import 'package:flutter/material.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/features/hot_campaigns/domain/hot_campaign_models.dart';
import 'package:saleeb_app/features/seasons/presentation/season_cubit.dart';
import 'package:saleeb_app/features/seasons/presentation/season_palette_builder.dart';

/// Localised text of a campaign field (falls back to the other language).
String hotText(BuildContext c, String ar, String en) => c.isArabic ? (ar.isEmpty ? en : ar) : (en.isEmpty ? ar : en);

extension HotCampaignText on HotCampaign {
  String name(BuildContext c) => hotText(c, nameAr, nameEn);
  String title(BuildContext c) {
    final t = hotText(c, titleAr, titleEn);
    return t.isEmpty ? name(c) : t;
  }

  String subtitle(BuildContext c) => hotText(c, subtitleAr, subtitleEn);
  String description(BuildContext c) => hotText(c, descriptionAr, descriptionEn);
  String cta(BuildContext c) => hotText(c, ctaAr, ctaEn);
}

/// The colours the widget and campaign page use. Derived from the active
/// seasonal theme (`seasonMode: auto`) or from a chosen season (`override`);
/// any colour the manager set explicitly wins. Purely visual: nothing here is
/// read by the schedule, audience or prize logic.
class HotLook {
  const HotLook({required this.background, required this.border, required this.glow, required this.icon, required this.accent, required this.text, required this.segments});

  final Color background;
  final Color border;
  final Color glow;
  final Color icon;
  final Color accent;
  final Color text;
  final List<Color> segments;

  factory HotLook.resolve(HotAppearance a, SeasonState season) {
    var theme = season.theme;
    if (a.seasonMode == 'override' && a.seasonId != null) {
      final def = season.catalog.seasonById(a.seasonId!);
      if (def != null) theme = season.catalog.themeFor(def);
    }
    final p = paletteOf(theme);
    return HotLook(
      background: a.backgroundColor != null ? Color(a.backgroundColor!) : p.primaryDark,
      border: a.borderColor != null ? Color(a.borderColor!) : p.accent,
      glow: a.glowColor != null ? Color(a.glowColor!) : p.accentLight,
      icon: a.iconColor != null ? Color(a.iconColor!) : p.card,
      accent: p.accent,
      text: p.textDark,
      segments: [p.primary, p.accent, p.primaryLight, p.accentLight, p.primaryDark],
    );
  }
}
