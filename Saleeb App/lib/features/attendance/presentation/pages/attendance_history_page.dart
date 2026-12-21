import 'package:saleeb_app/features/attendance/domain/entities/attendance_entities.dart';
import 'package:saleeb_app/core/widgets/windowed_list_view.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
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
              return WindowedListView<StudentAttendanceEntry>(
                pageSize: 30,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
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
              );
          }
        },
      ),
    );
  }
}
