import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_design.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/animations.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/features/seasons/domain/season_models.dart';
import 'package:saleeb_app/features/seasons/domain/season_repository.dart';
import 'package:saleeb_app/features/seasons/domain/season_theme.dart';
import 'package:saleeb_app/features/seasons/presentation/season_cubit.dart';
import 'package:saleeb_app/features/seasons/presentation/season_palette_builder.dart';

/// A gallery of the Church seasons and occasions. The person can preview the
/// look of any season for themselves; the preview is local and never changes
/// what other users see.
class SeasonGalleryPage extends StatelessWidget {
  const SeasonGalleryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SaleebPage(
      title: context.t('season.galleryTitle'),
      subtitle: context.t('season.gallerySubtitle'),
      onBack: context.backOrHome,
      child: BlocBuilder<SeasonCubit, SeasonState>(
        builder: (context, s) {
          if (!s.loaded) {
            return const Center(child: CircularProgressIndicator());
          }
          final seasons = [
            for (final d in s.catalog.seasons)
              if (d.enabled) d,
          ];
          final activeId = s.active?.season.id;
          final previewId = s.previewSeasonId;
          return LayoutBuilder(
            builder: (context, box) {
              final gutter = box.maxWidth >= 1000 ? 24.0 : 16.0;
              return SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(gutter, 4, gutter, 28),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1080),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (s.isPreviewing)
                          _PreviewBanner(
                            onStop: () =>
                                context.read<SeasonCubit>().stopPreview(),
                          ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(
                            context.t('season.galleryTapHint'),
                            style: AppText.bodyMuted,
                          ),
                        ),
                        if (seasons.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              context.t('season.galleryEmpty'),
                              style: AppText.bodyMuted,
                            ),
                          )
                        else
                          _GalleryGrid(
                            seasons: seasons,
                            catalog: s.catalog,
                            activeId: activeId,
                            previewId: previewId,
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _PreviewBanner extends StatelessWidget {
  const _PreviewBanner({required this.onStop});

  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) => SaleebCard(
    margin: const EdgeInsets.only(bottom: 12),
    gradient: LinearGradient(
      colors: [AppColors.goldSoft, AppColors.goldLight],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.visibility_outlined, color: AppColors.wine),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                context.t('season.previewing'),
                style: AppText.body.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SecondaryButton(
          label: context.t('season.stopPreview'),
          icon: Icons.close_rounded,
          onPressed: onStop,
        ),
      ],
    ),
  );
}

class _GalleryGrid extends StatelessWidget {
  const _GalleryGrid({
    required this.seasons,
    required this.catalog,
    required this.activeId,
    required this.previewId,
  });

  final List<SeasonDefinition> seasons;
  final SeasonCatalog catalog;
  final String? activeId;
  final String? previewId;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(
      context,
    ).scale(1).clamp(1.0, 1.8).toDouble();
    final extent = (126 * textScale).clamp(126.0, 200.0);
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        final columns = (width / 168).floor().clamp(2, 5);
        // A 320 px phone shows two tiles only if they stay readable.
        final cols = width < 300 ? 1 : columns;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: seasons.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: extent,
          ),
          itemBuilder: (context, i) {
            final def = seasons[i];
            final selected = previewId == def.id;
            return _SeasonTile(
              season: def,
              theme: catalog.themeFor(def),
              active: activeId == def.id,
              previewing: selected,
              onTap: () {
                final cubit = context.read<SeasonCubit>();
                if (selected) {
                  cubit.stopPreview();
                } else {
                  cubit.preview(def.id);
                }
              },
            );
          },
        );
      },
    );
  }
}

class _SeasonTile extends StatelessWidget {
  const _SeasonTile({
    required this.season,
    required this.theme,
    required this.active,
    required this.previewing,
    required this.onTap,
  });

  final SeasonDefinition season;
  final SeasonTheme theme;
  final bool active;
  final bool previewing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(theme);
    final ar = context.isArabic;
    final name = (ar ? season.nameAr : season.nameEn).trim().isNotEmpty
        ? (ar ? season.nameAr : season.nameEn)
        : (ar ? season.nameEn : season.nameAr);
    final foreground = p.primary.computeLuminance() > 0.55
        ? p.textDark
        : AppColors.white;
    final soft = foreground.withValues(alpha: 0.86);
    return TapScale(
      onTap: onTap,
      child: Semantics(
        button: true,
        selected: previewing,
        label: name,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [p.primaryLight, p.primary, p.primaryDark],
            ),
            borderRadius: BorderRadius.circular(AppRadii.card),
            border: Border.all(
              color: previewing
                  ? AppColors.goldLight
                  : active
                  ? AppColors.gold.withValues(alpha: 0.9)
                  : AppColors.white.withValues(alpha: 0.16),
              width: previewing || active ? 2.2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              PositionedDirectional(
                end: -18,
                top: -18,
                child: Icon(
                  _iconFor(season.kind),
                  size: 92,
                  color: foreground.withValues(alpha: 0.10),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: foreground.withValues(alpha: 0.18),
                          ),
                          child: Icon(
                            _iconFor(season.kind),
                            size: 19,
                            color: foreground,
                          ),
                        ),
                        const Spacer(),
                        if (previewing || active)
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.gold,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                context.t(
                                  previewing
                                      ? 'season.previewTag'
                                      : 'season.activeNow',
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.caption.copyWith(
                                  color: AppColors.textDark,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.h3.copyWith(color: foreground, fontSize: 15),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.t('season.kind.${season.kind.name}'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption.copyWith(color: soft, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

IconData _iconFor(SeasonKind kind) => switch (kind) {
  SeasonKind.fast => Icons.nights_stay_rounded,
  SeasonKind.feast => Icons.celebration_rounded,
  SeasonKind.season => Icons.auto_awesome_rounded,
  SeasonKind.custom => Icons.star_rounded,
  SeasonKind.occasion => Icons.stars_rounded,
  SeasonKind.regular => Icons.wb_sunny_rounded,
};
