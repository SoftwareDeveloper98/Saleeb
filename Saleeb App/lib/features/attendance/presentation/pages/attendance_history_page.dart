import 'package:saleeb_app/features/attendance/domain/entities/attendance_entities.dart';
import 'package:saleeb_app/core/widgets/windowed_list_view.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/layout/responsive.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/utils/arabic.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/core/widgets/state_views.dart';
import 'package:saleeb_app/features/attendance/presentation/attendance_ui.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/sessions_cubit.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/student_history_cubit.dart';

/// "سجل الحضور" - the student's own attendance history.
class AttendanceHistoryPage extends StatelessWidget {
  const AttendanceHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SaleebPage(
      title: context.t('attendance.history.title'),
      onBack: () => context.pop(),
      child: BlocBuilder<StudentHistoryCubit, StudentHistoryState>(
        builder: (context, state) {
          switch (state.status) {
            case LoadStatus.loading:
              return const SkeletonList(count: 4, itemHeight: 70);
            case LoadStatus.failure:
              return ErrorState(
                onRetry: () => context.read<StudentHistoryCubit>().load(),
              );
            case LoadStatus.success:
              if (state.entries.isEmpty) {
                return EmptyState(
                  icon: Icons.event_available_outlined,
                  title: context.t('attendance.history.emptyTitle'),
                  message: context.t('attendance.history.emptyMsg'),
                );
              }
              final gutter = MediaQuery.sizeOf(context).width >= 1000 ? 24.0 : 16.0;
              return ReadableWidth(
                maxWidth: 820,
                child: WindowedListView<StudentAttendanceEntry>(
                pageSize: 30,
                padding: EdgeInsets.fromLTRB(gutter, 0, gutter, 24),
                items: state.entries,
                header: [
                  SaleebCard(
                    child: Row(
                      children: [
                        SizedBox(
                          width: 64,
                          height: 64,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              SizedBox.expand(
                                child: CircularProgressIndicator(
                                  value: state.rate,
                                  strokeWidth: 7,
                                  color: AppColors.wine,
                                  backgroundColor: AppColors.lavender,
                                ),
                              ),
                              Text(
                                context.t('attendance.history.percent', {'n': ar((state.rate * 100).round())}),
                                style: AppText.h3,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(context.t('attendance.history.rate'), style: AppText.h2),
                              Text(
                                context.t('attendance.history.attended', {
                                  'n': ar(state.attended),
                                  'total': ar(state.entries.length),
                                }),
                                style: AppText.bodyMuted,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _StreakCard(entries: state.entries),
                  const SizedBox(height: 12),
                ],
                itemBuilder: (context, e, _) =>
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: SaleebCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Icon(e.status.icon, color: e.status.color),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    e.session.displayTitle,
                                    style: AppText.h3.copyWith(fontSize: 15),
                                  ),
                                  Text(
                                    e.session.scheduledAt.arabicDayMonth,
                                    style: AppText.caption,
                                  ),
                                ],
                              ),
                            ),
                            StatusChip.attendance(e.status),
                          ],
                        ),
                      ),
                    ),
              ),
              );
          }
        },
      ),
    );
  }
}

/// A compact strip of the last four weeks: one cell per day, coloured by the
/// attendance status recorded on that day.
class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.entries});

  final List<StudentAttendanceEntry> entries;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const SizedBox.shrink();
    final latest = entries.map((e) => e.session.scheduledAt).reduce((a, b) => a.isAfter(b) ? a : b);
    final end = DateUtils.dateOnly(latest);
    final byDay = <DateTime, AttendanceStatus>{};
    for (final e in entries) {
      byDay[DateUtils.dateOnly(e.session.scheduledAt)] = e.status;
    }
    final days = [for (var i = 27; i >= 0; i--) end.subtract(Duration(days: i))];
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
    final cell = (30 * scale).clamp(30.0, 46.0);
    return SaleebCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.t('attendance.streak'), style: AppText.h3),
          const SizedBox(height: 2),
          Text(context.t('attendance.streakHint'), style: AppText.caption),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, box) {
              final cols = box.maxWidth >= 520 ? 14 : 7;
              final rows = (days.length / cols).ceil();
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: rows * cols,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  mainAxisExtent: cell,
                ),
                itemBuilder: (context, i) {
                  if (i >= days.length) return const SizedBox.shrink();
                  final day = days[i];
                  final status = byDay[day];
                  final color = status?.color ?? AppColors.textMuted;
                  final label =
                      '${context.l10n.date(day)}${status == null ? '' : ' · ${status.label}'}';
                  return Tooltip(
                    message: label,
                    child: Semantics(
                      label: label,
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: status == null
                              ? AppColors.lavender.withValues(alpha: 0.55)
                              : color.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: status == null
                                ? Colors.transparent
                                : color.withValues(alpha: 0.55),
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Padding(
                            padding: const EdgeInsets.all(3),
                            child: Text(
                              ar(day.day),
                              style: AppText.caption.copyWith(
                                color: status == null
                                    ? AppColors.textMuted
                                    : color,
                                fontWeight: FontWeight.w800,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
