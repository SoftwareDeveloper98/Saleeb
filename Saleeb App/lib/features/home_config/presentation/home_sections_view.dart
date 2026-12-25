import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';
import 'package:saleeb_app/features/gamification/presentation/student/gami_student_pages.dart' show GamiHomeCard;
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_assets.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/theme/saleeb_palette.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/performance/lifecycle_timer.dart';
import 'package:saleeb_app/core/theme/app_design.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/utils/arabic.dart' as digits;
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/gold_pill.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/features/home/domain/entities/student_home.dart';
import 'package:saleeb_app/features/home_config/domain/home_config.dart';
import 'package:saleeb_app/features/home_config/domain/home_config_repository.dart';
import 'package:saleeb_app/features/family_content/domain/daily_verse.dart';
import 'package:saleeb_app/features/home_config/presentation/home_config_cubit.dart';
import 'package:saleeb_app/features/home_config/presentation/home_presets.dart';
import 'package:saleeb_app/features/home_config/presentation/promo_carousel.dart';
import 'package:saleeb_app/features/seasons/presentation/season_banner.dart';
import 'package:saleeb_app/features/shop/presentation/student/offer_banner.dart';
import 'package:saleeb_app/core/time/trusted_clock.dart';

/// Sample data for the admin preview (no real student behind it). The verse
/// is the family's own, resolved by the central resolver; [verse] null means
/// "nothing scheduled", which the preview shows as an empty verse block.
StudentHomeData homePreviewData({DailyVerse? verse, DateTime? now}) => StudentHomeData(
  displayName: '',
  verseReference: verse?.reference(true) ?? '',
  verseText: verse?.textAr ?? '',
  verseReferenceEn: verse?.reference(false) ?? '',
  verseTextEn: verse?.textEn ?? '',
  verseReflection: verse?.reflectionAr ?? '',
  verseReflectionEn: verse?.reflectionEn ?? '',
  verseImage: verse?.image,
  nextMeeting: (now ?? DateTime.now()).add(const Duration(days: 3)),
  announcementTitle: null,
);

/// Renders the sections of a [HomeConfig] for one audience. Used by the real
/// home page and by the admin preview, so what the admin sees is what users
/// get.
///
/// Time is the trusted Cairo clock (never the device clock), re-evaluated
/// every 30 seconds, so a scheduled banner or section appears and an expired
/// one disappears while the page stays open.
class HomeSectionsView extends StatefulWidget {
  const HomeSectionsView({required this.config, required this.data, required this.roleId, this.now, this.onNavigate, super.key});

  final HomeConfig config;
  final StudentHomeData data;
  final String roleId;

  /// Tests / preview can pin the clock.
  final DateTime? now;

  /// Preview mode swallows taps.
  final void Function(String? route)? onNavigate;

  @override
  State<HomeSectionsView> createState() => _HomeSectionsViewState();
}

class _HomeSectionsViewState extends State<HomeSectionsView> {
  LifecyclePeriodicTimer? _tick;

  @override
  void initState() {
    super.initState();
    if (widget.now == null) {
      _tick = LifecyclePeriodicTimer(
        interval: const Duration(seconds: 60),
        skipWhileBusy: true,
        onTick: () {
          if (!mounted) return;
          // Live page only: pick up a newly published layout, then re-judge the clock.
          if (widget.onNavigate == null && sl.isRegistered<HomeConfigCubit>()) sl<HomeConfigCubit>().refresh();
          setState(() {});
        },
      );
    }
  }

  @override
  void dispose() {
    _tick?.dispose();
    super.dispose();
  }

  DateTime get _now => widget.now ?? (sl.isRegistered<TrustedClock>() ? sl<TrustedClock>().now() : DateTime.now());

  @override
  Widget build(BuildContext context) {
    final now = _now;
    final list = widget.config.visibleFor(widget.roleId, now);
    final ar = context.isArabic;
    final nav = widget.onNavigate ?? (r) => openHomeRoute(context, r);
    final preview = widget.onNavigate != null;
    final data = widget.data;
    final roleId = widget.roleId;
    final children = <Widget>[];
    for (final s in list) {
      final w = switch (s.type) {
        HomeSectionType.verse => data.hasVerse ? _Verse(section: s, data: data, ar: ar) : const SizedBox.shrink(),
        HomeSectionType.nextMeeting => _Meeting(section: s, data: data, ar: ar, onTap: () => nav('qr')),
        HomeSectionType.announcements => _Announcements(
          section: s,
          data: data,
          ar: ar,
          showFallback: preview || roleId != 'student',
        ),
        HomeSectionType.shortcuts => _Shortcuts(section: s, ar: ar, nav: nav),
        HomeSectionType.banner => _Banners(section: s, ar: ar, nav: nav, roleId: roleId, now: now),
        HomeSectionType.promoCards => _Promo(section: s, ar: ar, nav: nav),
        HomeSectionType.featured => _Featured(section: s, ar: ar, nav: nav),
        HomeSectionType.custom => _Custom(section: s, ar: ar, nav: nav),
        HomeSectionType.offers => ShopOfferBanner(
          key: ValueKey('offers-${s.id}'),
          title: s.title(ar).isEmpty ? null : s.title(ar),
          maxItems: s.num_(HomeSettings.maxItems, 6),
          featuredIds: s.list(HomeSettings.featuredIds),
          showCountdown: s.flag(HomeSettings.countdown, true),
          showViewAll: s.flag(HomeSettings.viewAll, false),
          list: s.str(HomeSettings.layout, 'carousel') == 'list',
          preview: preview,
        ),
        HomeSectionType.seasonBanner => SeasonBanner(
          key: ValueKey('season-${s.id}'),
          padding: EdgeInsets.zero,
          showName: s.flag(HomeSettings.showName, true),
          showGreeting: s.flag(HomeSettings.showGreeting, true),
          showTitle: s.flag(HomeSettings.showTitle, true),
          showBody: s.flag(HomeSettings.showBody, true),
          showImage: s.flag(HomeSettings.showImage, true),
          showLinks: s.flag(HomeSettings.showLinks, true),
          maxLinks: s.num_(HomeSettings.maxItems, 8),
          linkKinds: s.settings.containsKey(HomeSettings.linkKinds) ? s.list(HomeSettings.linkKinds) : HomeSettings.allLinkKinds,
          greetingOverrideAr: s.titleAr,
          greetingOverrideEn: s.titleEn,
          bodyOverrideAr: s.descAr,
          bodyOverrideEn: s.descEn,
        ),
        // The Competitions & Achievements banner: live points / rank / next challenge for a
        // student; the admin preview (no student behind it) shows its entry card in the same place.
        HomeSectionType.competitions => preview || roleId != 'student' ? _ModuleCard(section: s, ar: ar, nav: nav) : const GamiHomeCard(),
        HomeSectionType.events || HomeSectionType.wheel || HomeSectionType.bibleReading || HomeSectionType.agpeya || HomeSectionType.community || HomeSectionType.products => _ModuleCard(section: s, ar: ar, nav: nav),
      };
      if (s.type == HomeSectionType.banner && s.activeItems(roleId, now).isEmpty) continue; // no empty gap
      children.add(_Appear(key: ValueKey('sec-${s.id}'), pad: s.type != HomeSectionType.offers, child: w));
    }
    final gutter = MediaQuery.sizeOf(context).width >= 1000 ? 24.0 : 16.0;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: gutter),
      child: Column(children: children),
    );
  }
}

/// Fade + slide in when a section first appears.
class _Appear extends StatelessWidget {
  const _Appear({required this.child, this.pad = true, super.key});

  final Widget child;
  final bool pad;

  @override
  Widget build(BuildContext context) {
    final gap = EdgeInsets.only(bottom: pad ? 12 : 0);
    if (MediaQuery.disableAnimationsOf(context)) return Padding(padding: gap, child: child);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
      builder: (context, t, c) => Opacity(opacity: t, child: Transform.translate(offset: Offset(0, 14 * (1 - t)), child: c)),
      child: AnimatedSize(duration: const Duration(milliseconds: 300), alignment: Alignment.topCenter, child: Padding(padding: gap, child: child)),
    );
  }
}

/// A "go to this module" card for the module section types.
class _ModuleCard extends StatelessWidget {
  const _ModuleCard({required this.section, required this.ar, required this.nav});

  final HomeSection section;
  final bool ar;
  final void Function(String?) nav;

  @override
  Widget build(BuildContext context) {
    final route = section.str(HomeSettings.route, homeModuleRoute[section.type] ?? 'shop');
    final title = section.title(ar).isEmpty ? context.t('home.type.${section.type.name}') : section.title(ar);
    final desc = section.description(ar);
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(AppRadii.control),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.control)),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [context.palette.primaryLight, context.palette.primary],
            ),
            borderRadius: BorderRadius.circular(AppRadii.control),
          ),
          child: Icon(homeIcon(section.icon, Icons.widgets_outlined), color: AppColors.onWineGradient),
        ),
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.h3),
        subtitle: desc.isEmpty ? null : Text(desc, maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: const DirectionalIcon(Icons.chevron_right_rounded),
        onTap: () => nav(route),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.section, this.ar);

  final HomeSection section;
  final bool ar;

  @override
  Widget build(BuildContext context) {
    final t = section.title(ar);
    if (t.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 10),
      child: SectionTitle(t),
    );
  }
}

class _Verse extends StatelessWidget {
  const _Verse({required this.section, required this.data, required this.ar});

  final HomeSection section;
  final StudentHomeData data;
  final bool ar;

  @override
  Widget build(BuildContext context) {
    final title = section.title(ar);
    // The card grows with the verse (never clipped); 150 is only the minimum.
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        constraints: const BoxConstraints(minHeight: 150),
        decoration: BoxDecoration(gradient: AppColors.cardGradient),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 5,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (title.isNotEmpty) Text(title, style: AppText.caption.copyWith(color: AppColors.wine, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(data.verseTextFor(ar), style: AppText.h2.copyWith(fontSize: 17)),
                      const SizedBox(height: 6),
                      GoldPill(data.verseReferenceFor(ar), rays: false, large: false),
                    ],
                  ),
                ),
              ),
              Expanded(flex: 5, child: AppImage(data.verseImage ?? section.image ?? AppAssets.heroHome, width: double.infinity)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Meeting extends StatelessWidget {
  const _Meeting({required this.section, required this.data, required this.ar, required this.onTap});

  final HomeSection section;
  final StudentHomeData data;
  final bool ar;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final m = data.nextMeeting;
    if (m == null) return const SizedBox.shrink();
    final h12 = m.hour % 12 == 0 ? 12 : m.hour % 12;
    final title = section.title(ar);
    return SaleebCard(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final details = Row(
            children: [
              Icon(homeIcon(section.icon, Icons.calendar_month_rounded), size: 42, color: AppColors.wine),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title.isEmpty ? context.t('home.nextMeeting') : title, style: AppText.h3),
                    Text(
                      '${context.t('home.weekday.${m.weekday}')} ${ar ? digits.ar(h12) : '$h12'} ${context.t(m.hour < 12 ? 'home.am' : 'home.pm')}',
                      style: AppText.bodyMuted,
                    ),
                  ],
                ),
              ),
            ],
          );
          final action = PrimaryButton(
            label: context.t('home.checkIn'),
            icon: Icons.qr_code_2_rounded,
            dense: true,
            onPressed: onTap,
          );
          if (constraints.maxWidth < 440) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [details, const SizedBox(height: 12), action],
            );
          }
          return Row(
            children: [
              Expanded(child: details),
              const SizedBox(width: 12),
              SizedBox(width: 150, child: action),
            ],
          );
        },
      ),
    );
  }
}

class _Announcements extends StatelessWidget {
  const _Announcements({
    required this.section,
    required this.data,
    required this.ar,
    required this.showFallback,
  });

  final HomeSection section;
  final StudentHomeData data;
  final bool ar;
  final bool showFallback;

  @override
  Widget build(BuildContext context) {
    final items = [for (final i in section.items) if (i.enabled) i];
    final cards = <Widget>[];
    for (final i in items) {
      cards.add(_announce(i.title(ar), i.subtitle(ar), homeIcon(i.icon ?? section.icon, Icons.campaign_outlined)));
    }
    if (showFallback && cards.isEmpty && data.announcementTitle != null) {
      cards.add(
        _announce(
          localizedText(data.announcementTitle!, data.announcementTitleEn),
          localizedText(data.announcementBody ?? '', data.announcementBodyEn),
          homeIcon(section.icon, Icons.campaign_outlined),
        ),
      );
    }
    if (cards.isEmpty) return const SizedBox.shrink();
    return Column(children: [for (final c in cards) Padding(padding: const EdgeInsets.only(bottom: 8), child: c)]);
  }

  Widget _announce(String title, String body, IconData icon) => SaleebCard(
    gradient: LinearGradient(colors: [AppColors.goldSoft, AppColors.goldLight]),
    child: Row(
      children: [
        Icon(icon, color: AppColors.wine, size: 30),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [Text(title, style: AppText.h3), if (body.isNotEmpty) Text(body, style: AppText.bodyMuted)],
          ),
        ),
      ],
    ),
  );
}

class _Shortcuts extends StatelessWidget {
  const _Shortcuts({required this.section, required this.ar, required this.nav});

  final HomeSection section;
  final bool ar;
  final void Function(String?) nav;

  @override
  Widget build(BuildContext context) {
    final items = [for (final i in section.items) if (i.enabled) i];
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Heading(section, ar),
        LayoutBuilder(
          builder: (context, box) {
            // Phones keep 3 columns; wider screens (tablet / web) add columns
            // so tiles stay a comfortable size instead of stretching.
            const gap = 10.0;
            final cols = ((box.maxWidth + gap) / (118 + gap)).floor().clamp(3, 8);
            final tileW = (box.maxWidth - gap * (cols - 1)) / cols;
            final wide = tileW >= 120;
            final text = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.6);
            final iconSize = wide ? 38.0 : 32.0;
            final height = (iconSize + 14 + 16 + 4 + 2 * 15 * text + 8).clamp(100.0, 210.0);
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                mainAxisSpacing: gap,
                crossAxisSpacing: gap,
                mainAxisExtent: height,
              ),
              itemBuilder: (context, k) {
                final i = items[k];
                return SaleebCard(
                  onTap: () => nav(i.route),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: iconSize + 14,
                        height: iconSize + 14,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: AlignmentDirectional.topStart,
                            end: AlignmentDirectional.bottomEnd,
                            colors: [context.palette.primaryLight, context.palette.primary],
                          ),
                          borderRadius: BorderRadius.circular(AppRadii.control),
                        ),
                        child: Icon(homeIcon(i.icon), size: iconSize * 0.7, color: AppColors.onWineGradient),
                      ),
                      const SizedBox(height: 6),
                      Flexible(child: Text(i.title(ar), style: AppText.chip, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis)),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}

class _ImageCard extends StatelessWidget {
  const _ImageCard({required this.image, required this.title, this.height = 118, required this.onTap});

  final String? image;
  final String title;
  final double height;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Semantics(
      button: true,
      label: title,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: SizedBox(
          height: height,
          child: Stack(
            fit: StackFit.expand,
            children: [
              image == null ? Container(color: AppColors.lavender) : AppImage(image!),
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  margin: const EdgeInsets.all(10),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  decoration: BoxDecoration(gradient: AppColors.goldGradient, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.gold)),
                  child: Text(title, style: AppText.chip, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Banners extends StatelessWidget {
  const _Banners({required this.section, required this.ar, required this.nav, required this.roleId, required this.now});

  final HomeSection section;
  final bool ar;
  final void Function(String?) nav;
  final String roleId;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    // Only active, in-window, audience-eligible banners, highest priority
    // first. None left = the whole section disappears (no empty space).
    final items = section.activeItems(roleId, now);
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Heading(section, ar),
        PromoCarousel(
          items: items,
          ar: ar,
          nav: nav,
          autoSlide: section.flag(HomeSettings.autoSlide, true),
          interval: Duration(seconds: section.num_(HomeSettings.intervalSec, 5)),
          arrows: section.flag(HomeSettings.arrows, true),
          dots: section.flag(HomeSettings.dots, true),
          aspect: section.str(HomeSettings.aspect, 'wide'),
        ),
      ],
    );
  }
}

class _Promo extends StatelessWidget {
  const _Promo({required this.section, required this.ar, required this.nav});

  final HomeSection section;
  final bool ar;
  final void Function(String?) nav;

  @override
  Widget build(BuildContext context) {
    final items = [for (final i in section.items) if (i.enabled) i];
    if (items.isEmpty) return const SizedBox.shrink();
    final rows = <Widget>[];
    for (var k = 0; k < items.length; k += 2) {
      final a = items[k];
      final b = k + 1 < items.length ? items[k + 1] : null;
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: b == null
              ? _ImageCard(image: a.image, title: a.title(ar), height: 130, onTap: () => nav(a.route))
              : Row(
                  children: [
                    Expanded(child: _ImageCard(image: a.image, title: a.title(ar), onTap: () => nav(a.route))),
                    const SizedBox(width: 10),
                    Expanded(child: _ImageCard(image: b.image, title: b.title(ar), onTap: () => nav(b.route))),
                  ],
                ),
        ),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_Heading(section, ar), ...rows]);
  }
}

/// A free-form block: heading, description and optional linked cards.
/// Lets a family add things like a spiritual message, articles, a reading
/// schedule or service activities without a new widget per idea.
class _Custom extends StatelessWidget {
  const _Custom({required this.section, required this.ar, required this.nav});

  final HomeSection section;
  final bool ar;
  final void Function(String?) nav;

  @override
  Widget build(BuildContext context) {
    final items = [for (final i in section.items) if (i.enabled) i];
    final desc = section.description(ar);
    if (items.isEmpty && desc.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Heading(section, ar),
        if (desc.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(desc, style: AppText.body)),
        for (final i in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(AppRadii.control),
              child: ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.control)),
                title: Text(i.title(ar), maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: i.subtitle(ar).isEmpty ? null : Text(i.subtitle(ar), maxLines: 3, overflow: TextOverflow.ellipsis),
                trailing: i.route == null ? null : const DirectionalIcon(Icons.chevron_right_rounded),
                onTap: i.route == null ? null : () => nav(i.route),
              ),
            ),
          ),
      ],
    );
  }
}

class _Featured extends StatelessWidget {
  const _Featured({required this.section, required this.ar, required this.nav});

  final HomeSection section;
  final bool ar;
  final void Function(String?) nav;

  @override
  Widget build(BuildContext context) {
    final items = [for (final i in section.items) if (i.enabled && i.refId != null) i];
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Heading(section, ar),
        for (final i in items) _FeaturedTile(source: section.source, item: i, icon: homeIcon(section.icon, Icons.star_outline_rounded), ar: ar, nav: nav),
      ],
    );
  }
}

class _FeaturedTile extends StatefulWidget {
  const _FeaturedTile({required this.source, required this.item, required this.icon, required this.ar, required this.nav});

  final FeaturedSource source;
  final HomeItem item;
  final IconData icon;
  final bool ar;
  final void Function(String?) nav;

  @override
  State<_FeaturedTile> createState() => _FeaturedTileState();
}

class _FeaturedTileState extends State<_FeaturedTile> {
  late final Future<HomeResolved?> _f = sl<HomeConfigRepository>().resolve(widget.source, widget.item.refId!).then((r) => r.valueOrNull);

  @override
  Widget build(BuildContext context) => FutureBuilder<HomeResolved?>(
    future: _f,
    builder: (context, snap) {
      final r = snap.data;
      // Deleted / disabled targets simply drop out of the page.
      if (r == null) return const SizedBox.shrink();
      final custom = widget.item.title(widget.ar);
      final sub = widget.item.subtitle(widget.ar);
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: SaleebCard(
          onTap: r.route == null ? null : () => widget.nav(r.route),
          child: Row(
            children: [
              if (r.image != null) ClipRRect(borderRadius: BorderRadius.circular(12), child: AppImage(r.image!, width: 52, height: 52)) else Icon(widget.icon, color: AppColors.wine, size: 34),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(custom.isEmpty ? r.title : custom, style: AppText.h3, maxLines: 2, overflow: TextOverflow.ellipsis),
                    if ((sub.isEmpty ? r.subtitle : sub).isNotEmpty) Text(sub.isEmpty ? r.subtitle : sub, style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
