import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/features/seasons/domain/season_models.dart';
import 'package:saleeb_app/features/seasons/presentation/season_cubit.dart';

/// A small seasonal sticker for the profile header: the active feast or fast
/// name with its icon. Renders nothing on regular days or previews.
///
/// The pill wraps and ellipses its label, so it stays inside narrow headers
/// and large text sizes.
class SeasonSticker extends StatelessWidget {
  const SeasonSticker({super.key, this.dark = false});

  /// Use light text when placed on a dark gradient header.
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SeasonCubit, SeasonState>(
      buildWhen: (a, b) => a.season?.id != b.season?.id,
      builder: (context, s) {
        final season = s.season;
        if (!s.loaded || season == null || season.id == 'regular' || s.isPreviewing) {
          return const SizedBox.shrink();
        }
        final ar = context.isArabic;
        final name = (ar ? season.nameAr : season.nameEn).trim().isNotEmpty
            ? (ar ? season.nameAr : season.nameEn)
            : (ar ? season.nameEn : season.nameAr);
        if (name.trim().isEmpty) return const SizedBox.shrink();
        final fg = dark ? AppColors.white : AppColors.wine;
        final bg = dark ? AppColors.white.withValues(alpha: 0.18) : AppColors.goldSoft;
        return Semantics(
          label: name,
          child: ExcludeSemantics(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: fg.withValues(alpha: 0.25)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(_iconFor(season.kind), size: 14, color: fg),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption.copyWith(
                        color: fg,
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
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
