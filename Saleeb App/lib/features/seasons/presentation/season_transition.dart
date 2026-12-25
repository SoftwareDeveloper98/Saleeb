import 'package:flutter/material.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/features/seasons/domain/season_content.dart';
import 'package:saleeb_app/features/seasons/domain/season_models.dart';
import 'package:saleeb_app/features/seasons/domain/season_theme.dart';
import 'package:saleeb_app/features/seasons/presentation/season_palette_builder.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';

/// A brief full-screen greeting shown when the active season changes while
/// the app is open (for example at midnight on the first day of a feast).
/// Purely decorative: it never blocks touches and skips when animations are
/// disabled.
class SeasonTransitionMoment extends StatelessWidget {
  const SeasonTransitionMoment({
    required this.season,
    required this.theme,
    required this.greeting,
    super.key,
  });

  final SeasonDefinition season;
  final SeasonTheme theme;
  final String greeting;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return const SizedBox.shrink();
    }
    final p = paletteOf(theme);
    final arabic = context.isArabic;
    final name = pick(season.nameAr, season.nameEn, arabic: arabic);
    final foreground = p.primary.computeLuminance() > 0.55
        ? p.textDark
        : AppColors.white;
    final soft = foreground.withValues(alpha: 0.86);
    return IgnorePointer(
      child: ExcludeSemantics(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 2400),
          curve: Curves.easeInOut,
          builder: (context, t, _) {
            final opacity = t < 0.12
                ? t / 0.12
                : (t > 0.78 ? (1 - t) / 0.22 : 1.0);
            final pop = t < 0.25
                ? 0.94 +
                      0.06 *
                          Curves.easeOutBack.transform(
                            (t / 0.25).clamp(0.0, 1.0),
                          )
                : 1.0;
            return Opacity(
              opacity: opacity.clamp(0.0, 1.0),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                    colors: [p.primaryDark, p.primary, p.accent],
                  ),
                ),
                child: Center(
                  child: Transform.scale(
                    scale: pop,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 84,
                              height: 84,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: foreground.withValues(alpha: 0.16),
                                border: Border.all(
                                  color: foreground.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Icon(
                                Icons.auto_awesome_rounded,
                                color: foreground,
                                size: 40,
                              ),
                            ),
                            const SizedBox(height: 18),
                            Text(
                              name,
                              textAlign: TextAlign.center,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.h1.copyWith(color: foreground),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              greeting,
                              textAlign: TextAlign.center,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body.copyWith(color: soft),
                            ),
                            const SizedBox(height: 18),
                            _Ornament(color: foreground),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Ornament extends StatelessWidget {
  const _Ornament({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < 3; i++)
        Container(
          width: i == 1 ? 10 : 6,
          height: i == 1 ? 10 : 6,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: i == 1 ? 0.85 : 0.5),
          ),
        ),
    ],
  );
}
