import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/theme/saleeb_palette.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/features/seasons/domain/season_content.dart';
import 'package:saleeb_app/features/seasons/domain/season_models.dart';
import 'package:saleeb_app/features/seasons/presentation/season_cubit.dart';

/// The seasonal greeting + banner + links, shown at the top of the home
/// pages. Renders nothing in the regular season when it has no content, so
/// ordinary days look exactly as before.
class SeasonBanner extends StatelessWidget {
  const SeasonBanner({
    this.padding = const EdgeInsets.fromLTRB(16, 0, 16, 12),
    this.showName = true,
    this.showGreeting = true,
    this.showTitle = true,
    this.showBody = true,
    this.showImage = true,
    this.showLinks = true,
    this.maxLinks = 8,
    this.linkKinds = const ['announcements', 'readings', 'prayers', 'activities', 'featured', 'events'],
    this.greetingOverrideAr = '',
    this.greetingOverrideEn = '',
    this.bodyOverrideAr = '',
    this.bodyOverrideEn = '',
    super.key,
  });

  final EdgeInsets padding;
  final bool showName;
  final bool showGreeting;
  final bool showTitle;
  final bool showBody;
  final bool showImage;
  final bool showLinks;
  final int maxLinks;

  /// Which groups of the season's links are listed.
  final List<String> linkKinds;

  /// Management text that replaces the season's own greeting / body (empty = keep).
  final String greetingOverrideAr;
  final String greetingOverrideEn;
  final String bodyOverrideAr;
  final String bodyOverrideEn;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SeasonCubit, SeasonState>(
      buildWhen: (a, b) => a.season?.id != b.season?.id || a.catalog != b.catalog || a.revision != b.revision,
      builder: (context, s) {
        final season = s.season;
        if (!s.loaded || season == null || season.id == 'regular') {
          return const SizedBox.shrink();
        }
        final ar = context.isArabic;
        final c = s.content;
        final name = pick(season.nameAr, season.nameEn, arabic: ar);
        final gOver = pick(greetingOverrideAr, greetingOverrideEn, arabic: ar);
        final bOver = pick(bodyOverrideAr, bodyOverrideEn, arabic: ar);
        final greeting = !showGreeting ? '' : (gOver.isNotEmpty ? gOver : (c == null ? '' : pick(c.greetingAr, c.greetingEn, arabic: ar)));
        final title = !showTitle || c == null ? '' : pick(c.bannerTitleAr, c.bannerTitleEn, arabic: ar);
        final body = !showBody ? '' : (bOver.isNotEmpty ? bOver : (c == null ? '' : pick(c.bannerBodyAr, c.bannerBodyEn, arabic: ar)));
        final image = showImage ? (c?.bannerImage ?? s.theme.bannerImage) : null;
        final foreground = AppColors.onWineGradient;
        final next = _nextOccurrence(s, season.id);
        return Padding(
          padding: padding,
          child: SaleebCard(
            padding: EdgeInsets.zero,
            radius: 26,
            gradient: AppColors.wineGradient,
            borderColor: AppColors.white.withValues(alpha: 0.18),
            child: Stack(
              children: [
                if (image != null)
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(25),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Opacity(opacity: 0.20, child: AppImage(image, fit: BoxFit.cover)),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: AlignmentDirectional.centerStart,
                                end: AlignmentDirectional.centerEnd,
                                colors: [
                                  context.palette.primaryDark.withValues(alpha: 0.55),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (showName) ...[
                            Icon(Icons.auto_awesome_rounded, color: AppColors.goldLight, size: 18),
                            const SizedBox(width: 6),
                          ],
                          Expanded(child: showName ? Text(name, style: AppText.body.copyWith(color: foreground, fontWeight: FontWeight.w700)) : const SizedBox.shrink()),
                          if (s.isPreviewing || s.isSimulating)
                            _Tag(context.t(s.isPreviewing ? 'season.previewTag' : 'season.simTag')),
                        ],
                      ),
                      if (showGreeting) ...[
                        const SizedBox(height: 6),
                        Text(
                          greeting.isNotEmpty ? greeting : context.t('season.genericGreeting'),
                          style: AppText.h2.copyWith(color: foreground),
                        ),
                      ],
                      if (title.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(title, style: AppText.h3.copyWith(color: foreground)),
                      ],
                      if (body.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(body, style: AppText.body.copyWith(color: foreground)),
                      ],
                      if (showLinks && c != null && !c.isEmpty) _Links(content: c, arabic: ar, kinds: linkKinds, max: maxLinks),
                      if (next != null)
                        _NextTeaser(
                          name: pick(next.$1.nameAr, next.$1.nameEn, arabic: ar),
                          dateLabel: context.l10n.date(next.$2.start),
                          startsInDays: _daysUntil(s.today, next.$2.start),
                          foreground: foreground,
                        ),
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
}

/// The next season (not the current one) that starts after today, if any.
(SeasonDefinition, DateSpan)? _nextOccurrence(SeasonState s, String currentId) {
  final catalog = s.catalog;
  final resolver = catalog.resolver();
  final today = s.today;
  (SeasonDefinition, DateSpan)? best;
  for (final def in catalog.seasons) {
    if (!def.enabled || def.id == currentId || def.id == 'regular') continue;
    if (def.rule.type == SeasonRuleType.none) continue;
    final seen = <String>{};
    for (final anchor in [today, DateTime.utc(today.year + 1, 6, 1)]) {
      for (final span in resolver.occurrences(def, anchor)) {
        final key = '${span.start.year}-${span.start.month}-${span.start.day}';
        if (!seen.add(key)) continue;
        if (!span.start.isAfter(today)) continue;
        if (span.start.difference(today).inDays > 400) continue;
        if (best == null || span.start.isBefore(best.$2.start)) best = (def, span);
      }
    }
  }
  return best;
}

/// Whole days between two calendar dates (never negative).
int _daysUntil(DateTime today, DateTime start) {
  final a = DateTime.utc(today.year, today.month, today.day);
  final b = DateTime.utc(start.year, start.month, start.day);
  final days = b.difference(a).inDays;
  return days < 0 ? 0 : days;
}

class _NextTeaser extends StatelessWidget {
  const _NextTeaser({
    required this.name,
    required this.dateLabel,
    required this.startsInDays,
    required this.foreground,
  });

  final String name;
  final String dateLabel;
  final int startsInDays;
  final Color foreground;

  String _countdown(BuildContext context) {
    if (startsInDays <= 0) return context.t('season.startsToday');
    if (startsInDays == 1) return context.t('season.startsTomorrow');
    return context.t('season.startsInDays', {'n': startsInDays});
  }

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: AppColors.white.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.white.withValues(alpha: 0.12)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.upcoming_rounded, size: 18, color: AppColors.goldLight),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${context.t('season.upNext')}: $name',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.caption.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$dateLabel · ${_countdown(context)}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.caption.copyWith(
                  color: foreground.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Tag extends StatelessWidget {
  const _Tag(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(color: AppColors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(10)),
    child: Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppText.caption.copyWith(color: AppColors.white),
    ),
  );
}

class _Links extends StatelessWidget {
  const _Links({required this.content, required this.arabic, required this.kinds, required this.max});

  final SeasonContent content;
  final bool arabic;
  final List<String> kinds;
  final int max;

  @override
  Widget build(BuildContext context) {
    final chips = <(IconData, String, String?)>[
      if (kinds.contains('announcements')) for (final a in content.announcements) (Icons.campaign_outlined, pick(a.titleAr, a.titleEn, arabic: arabic), a.route),
      if (kinds.contains('readings')) for (final r in content.readings) (Icons.menu_book_outlined, pick(r.refAr, r.refEn, arabic: arabic), r.route),
      if (kinds.contains('prayers')) for (final p in content.prayers) (Icons.self_improvement, pick(p.titleAr, p.titleEn, arabic: arabic), p.route),
      if (kinds.contains('activities')) for (final a in content.activities) (Icons.event_available_outlined, pick(a.titleAr, a.titleEn, arabic: arabic), a.route),
      if (kinds.contains('featured')) for (final f in content.featured) (Icons.forum_outlined, pick(f.titleAr, f.titleEn, arabic: arabic), f.route),
      if (kinds.contains('events')) for (final e in content.events) (Icons.event_outlined, pick(e.titleAr, e.titleEn, arabic: arabic), e.route),
    ].where((e) => e.$2.trim().isNotEmpty).toList();
    if (chips.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final c in chips.take(max))
            ActionChip(
              avatar: Icon(c.$1, size: 16, color: AppColors.wine),
              label: Text(c.$2, style: AppText.caption.copyWith(color: AppColors.textDark)),
              backgroundColor: AppColors.white.withValues(alpha: 0.92),
              side: BorderSide.none,
              onPressed: c.$3 != null && c.$3!.startsWith('/') ? () => context.push(c.$3!) : null,
            ),
        ],
      ),
    );
  }
}
