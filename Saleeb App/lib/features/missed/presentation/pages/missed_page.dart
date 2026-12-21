import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/constants/app_assets.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/gold_pill.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/core/utils/arabic.dart';
import 'package:saleeb_app/features/attendance/domain/entities/attendance_entities.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/student_history_cubit.dart';

/// "إيه اللي فاتك؟" - this week's content (reels) and meetings the student missed.
class MissedPage extends StatelessWidget {
  const MissedPage({super.key});

  @override
  Widget build(BuildContext context) {
    final missed = context.select(
      (StudentHistoryCubit c) => c.state.entries
          .where((e) => e.status == AttendanceStatus.absent)
          .toList(),
    );
    return SaleebPage(
      title: context.t('missed.title'),
      subtitle: context.t('missed.subtitle'),
      onBack: () => context.pop(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Center(
            child: GoldPill(
              context.t('missed.thisWeek'),
              rays: false,
              large: false,
            ),
          ),
          const SizedBox(height: 10),
          _ContentCard(
            image: AppAssets.thumbLesson,
            tag: context.t('missed.lessonTag'),
            title: context.t('missed.lessonTitle'),
            action: context.t('missed.lessonAction'),
          ),
          const SizedBox(height: 10),
          _ContentCard(
            image: AppAssets.thumbWorship,
            tag: context.t('missed.firstHourTag'),
            title: context.t('missed.firstHourTitle'),
            action: context.t('missed.firstHourAction'),
          ),
          const SizedBox(height: 16),
          Center(
            child: GoldPill(
              context.t('missed.missedMeetings'),
              rays: false,
              large: false,
            ),
          ),
          const SizedBox(height: 10),
          if (missed.isEmpty)
            SaleebCard(
              child: Text(
                context.t('missed.noMissed'),
                style: AppText.body,
                textAlign: TextAlign.center,
              ),
            )
          else
            for (final m in missed)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SaleebCard(
                  child: Row(
                    children: [
                      Icon(
                        Icons.event_busy_outlined,
                        color: AppColors.wine,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${m.session.displayTitle} — ${m.session.scheduledAt.arabicDayMonth}',
                          style: AppText.h3,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _ContentCard extends StatelessWidget {
  const _ContentCard({
    required this.image,
    required this.tag,
    required this.title,
    required this.action,
  });

  final String image;
  final String tag;
  final String title;
  final String action;

  @override
  Widget build(BuildContext context) {
    return SaleebCard(
      padding: EdgeInsets.zero,
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GoldPill(tag, rays: false, large: false),
                  const SizedBox(height: 8),
                  Text(title, style: AppText.h2),
                  const SizedBox(height: 8),
                  PrimaryButton(
                    label: action,
                    icon: Icons.play_circle_outline_rounded,
                    dense: true,
                    onPressed: () => context.go(AppRoutes.studentReels),
                  ),
                ],
              ),
            ),
          ),
          ClipRRect(
            borderRadius: const BorderRadiusDirectional.horizontal(
              end: Radius.circular(22),
            ),
            child: AppImage(image, width: 130, height: 150),
          ),
        ],
      ),
    );
  }
}
