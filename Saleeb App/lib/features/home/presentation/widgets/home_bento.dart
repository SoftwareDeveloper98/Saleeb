import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/theme/saleeb_palette.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_design.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/utils/arabic.dart' as digits;
import 'package:saleeb_app/core/widgets/animations.dart';
import 'package:saleeb_app/core/widgets/animated_counter.dart';
import 'package:saleeb_app/features/home/domain/entities/student_home.dart';
import 'package:saleeb_app/features/home_config/presentation/home_presets.dart';
import 'package:saleeb_app/features/rewards/presentation/cubit/points_cubit.dart';
import 'package:saleeb_app/features/seasons/presentation/season_cubit.dart';

/// A compact bento grid of the student's key facts: points, the active
/// season and the next meeting. Rows and tile sizes follow the available
/// width and the user's text scale.
class HomeBento extends StatelessWidget {
  const HomeBento({required this.data, super.key});

  final StudentHomeData data;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final points = context.select((PointsCubit c) => c.state.balance);
    final seasonState = context.watch<SeasonCubit>().state;
    final seasonName = seasonState.season == null
        ? ''
        : (context.isArabic
              ? seasonState.season!.nameAr
              : seasonState.season!.nameEn);
    final meeting = data.nextMeeting;
    final pointsTile = _BentoTile(
      icon: Icons.stars_rounded,
      label: context.t('home.bento.points'),
      value: context.l10n.number(points),
      counter: points,
      colors: [palette.primaryLight, palette.primary],
      foreground: AppColors.onWineGradient,
      onTap: () => context.go(AppRoutes.studentShop),
    );
    final seasonTile = _BentoTile(
      icon: Icons.palette_outlined,
      label: context.t('season.activeNow'),
      value: seasonName.isEmpty
          ? context.t('season.kind.regular')
          : seasonName,
      colors: [palette.primary, AppColors.purple],
      foreground: AppColors.onWineGradient,
      onTap: () => context.push(AppRoutes.seasonGallery),
    );
    final meetingTile = meeting == null
        ? null
        : _BentoTile(
            icon: Icons.event_available_rounded,
            label: context.t('home.nextMeeting'),
            value: _meetingLabel(context, meeting),
            colors: [
              palette.accentGradTop,
              palette.accentGradBottom,
            ],
            foreground: AppColors.onGoldGradient,
            onTap: () => openHomeRoute(context, 'qr'),
          );
    return LayoutBuilder(
      builder: (context, box) {
        const gap = 10.0;
        final width = box.maxWidth;
        final cols = width >= 900 ? 4 : (width >= 600 ? 3 : 2);
        final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
        final height = (108 * scale).clamp(108.0, 176.0);
        Widget row(List<(Widget, int)> items) => Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(width: gap),
              Expanded(
                flex: items[i].$2,
                child: SizedBox(height: height, child: items[i].$1),
              ),
            ],
          ],
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (cols >= 4 && meetingTile != null)
              row([(pointsTile, 2), (seasonTile, 1), (meetingTile, 1)])
            else if (cols >= 3) ...[
              row([(pointsTile, 2), (seasonTile, 1)]),
              if (meetingTile != null) ...[
                const SizedBox(height: gap),
                SizedBox(height: height, child: meetingTile),
              ],
            ] else ...[
              row([(pointsTile, 1), (seasonTile, 1)]),
              if (meetingTile != null) ...[
                const SizedBox(height: gap),
                SizedBox(height: height, child: meetingTile),
              ],
            ],
          ],
        );
      },
    );
  }

  String _meetingLabel(BuildContext context, DateTime m) {
    final h12 = m.hour % 12 == 0 ? 12 : m.hour % 12;
    final hour = context.isArabic ? digits.ar(h12) : '$h12';
    final period = context.t(m.hour < 12 ? 'home.am' : 'home.pm');
    return '${context.t('home.weekday.${m.weekday}')} $hour $period';
  }
}

class _BentoTile extends StatelessWidget {
  const _BentoTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.colors,
    required this.foreground,
    required this.onTap,
    this.counter,
  });

  final IconData icon;
  final String label;
  final String value;
  final List<Color> colors;
  final Color foreground;
  final VoidCallback onTap;

  /// When set the value is shown with an [AnimatedCounter] instead of static
  /// text (used for the live points balance).
  final int? counter;

  @override
  Widget build(BuildContext context) {
    final soft = foreground.withValues(alpha: 0.86);
    return TapScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: colors,
          ),
          borderRadius: BorderRadius.circular(AppRadii.card),
          boxShadow: [
            BoxShadow(
              color: colors.first.withValues(alpha: 0.20),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: foreground.withValues(alpha: 0.18),
                  ),
                  child: Icon(icon, size: 16, color: foreground),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(
                      color: soft,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            if (counter != null)
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: AnimatedCounter(
                  value: counter!,
                  style: AppText.h3.copyWith(color: foreground, fontSize: 17),
                ),
              )
            else
              Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.h3.copyWith(color: foreground, fontSize: 17),
              ),
          ],
        ),
      ),
    );
  }
}
