import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/storage/local_storage.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/layout/responsive.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/utils/arabic.dart';
import 'package:saleeb_app/core/widgets/app_snack.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/core/widgets/state_views.dart';
import 'package:saleeb_app/core/widgets/user_avatar.dart';
import 'package:saleeb_app/features/attendance/domain/entities/attendance_entities.dart';
import 'package:saleeb_app/features/attendance/domain/failures/attendance_failures.dart';
import 'package:saleeb_app/features/attendance/presentation/attendance_ui.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/session_detail_cubit.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/sessions_cubit.dart';

class SessionDetailPage extends StatelessWidget {
  const SessionDetailPage({super.key});

  Future<void> _scan(BuildContext context, String sessionId) async {
    // In-context permission: explain why the camera is needed before the OS
    // prompt appears (only once; the scanner shows a fallback if it is denied).
    final storage = sl<LocalStorage>();
    if (storage.readJson('camera_rationale_seen') != true) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(context.t('attendance.perm.title')),
          content: Text(context.t('attendance.perm.body')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(context.t('attendance.perm.notNow'))),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(context.t('attendance.perm.continue'))),
          ],
        ),
      );
      if (ok != true) return;
      await storage.writeJson('camera_rationale_seen', true);
    }
    if (!context.mounted) return;
    await context.push(AppRoutes.sessionScan(sessionId));
    if (context.mounted) context.read<SessionDetailCubit>().load(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SessionDetailCubit, SessionDetailState>(
      listenWhen: (p, c) =>
          c.notice != null ||
          (c.failure != null && c.status == LoadStatus.success),
      listener: (context, state) {
        if (state.notice != null) showAppSnack(context, state.notice!);
        if (state.failure is AttendanceFailure) {
          showAppSnack(
            context,
            attendanceFailureInfo(state.failure! as AttendanceFailure).title,
            error: true,
          );
        }
      },
      builder: (context, state) {
        final cubit = context.read<SessionDetailCubit>();
        final details = state.details;
        return SaleebPage(
          title: context.t('attendance.detail.title'),
          onBack: () => context.pop(),
          child: Builder(
            builder: (context) {
              if (state.status == LoadStatus.loading && details == null) {
                return const SkeletonList(count: 5, itemHeight: 70);
              }
              if (state.status == LoadStatus.failure || details == null) {
                final unauthorized = SessionDetailCubit.isUnauthorized(
                  state.failure,
                );
                return ErrorState(
                  message: unauthorized
                      ? context.t('attendance.detail.unauthorized')
                      : context.t('attendance.detail.loadFailed'),
                  onRetry: unauthorized ? null : cubit.load,
                );
              }
              final s = details.session;
              final rows = state.visibleRows;
              final gutter = MediaQuery.sizeOf(context).width >= 1000 ? 24.0 : 16.0;
              return ReadableWidth(
                maxWidth: 820,
                child: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(gutter, 0, gutter, 8),
                    child: SaleebCard(
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(s.displayTitle, style: AppText.h2),
                                    Text(
                                      '${s.scheduledAt.arabicDayMonth} • ${s.scheduledAt.arabicTime}',
                                      style: AppText.bodyMuted,
                                    ),
                                    Text(s.displayClassName, style: AppText.caption),
                                  ],
                                ),
                              ),
                              StatusChip(
                                label: s.status.label,
                                color: s.status.color,
                                background: s.status.color.withValues(
                                  alpha: 0.14,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              _Stat(
                                label: AttendanceStatus.present.label,
                                value: s.presentCount,
                                color: AppColors.success,
                              ),
                              _Stat(
                                label: AttendanceStatus.late.label,
                                value: s.lateCount,
                                color: AppColors.warning,
                              ),
                              _Stat(
                                label: AttendanceStatus.excused.label,
                                value: s.excusedCount,
                                color: AppColors.info,
                              ),
                              _Stat(
                                label: AttendanceStatus.absent.label,
                                value: s.status == SessionStatus.scheduled
                                    ? 0
                                    : s.absentCount,
                                color: AppColors.danger,
                              ),
                            ],
                          ),
                          if (s.status == SessionStatus.closed) ...[
                            const SizedBox(height: 8),
                            Text(
                              context.t('attendance.detail.summary', {
                                'n': ar(s.attendedCount),
                                'total': ar(s.totalStudents),
                              }),
                              style: AppText.body,
                            ),
                          ],
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: PrimaryButton(
                                  label: context.t('attendance.detail.scanQr'),
                                  icon: Icons.qr_code_scanner_rounded,
                                  dense: true,
                                  onPressed: s.isOpen
                                      ? () => _scan(context, s.id)
                                      : null,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: PrimaryButton(
                                  label: s.isOpen
                                      ? context.t('attendance.detail.closeSession')
                                      : context.t('attendance.detail.openSession'),
                                  icon: s.isOpen
                                      ? Icons.lock_outline_rounded
                                      : Icons.play_circle_outline_rounded,
                                  gold: true,
                                  dense: true,
                                  loading: state.busy,
                                  onPressed: cubit.toggleOpen,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: gutter),
                    child: TextField(
                      onChanged: cubit.setQuery,
                      style: AppText.body,
                      decoration: InputDecoration(
                        hintText: context.t('attendance.search'),
                        hintStyle: AppText.bodyMuted,
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          color: AppColors.wine,
                        ),
                        filled: true,
                        fillColor: AppColors.card,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(26),
                          borderSide: BorderSide(
                            color: AppColors.gold.withValues(alpha: 0.5),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(26),
                          borderSide: BorderSide(
                            color: AppColors.gold.withValues(alpha: 0.5),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: rows.isEmpty
                        ? EmptyState(
                            icon: Icons.person_search_outlined,
                            title: context.t('attendance.noMatches'),
                          )
                        : ListView.separated(
                            padding: EdgeInsets.fromLTRB(gutter, 0, gutter, 24),
                            itemCount: rows.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (_, i) => _StudentRowTile(
                              row: rows[i],
                              sessionClosedOrScheduled: !s.isOpen,
                              onTap: () => _showMarkSheet(context, rows[i]),
                            ),
                          ),
                  ),
                ],
              ),
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _showMarkSheet(BuildContext context, SessionRow row) async {
    final cubit = context.read<SessionDetailCubit>();
    final status = await showModalBottomSheet<AttendanceStatus>(
      context: context,
      backgroundColor: AppColors.ivory,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(context.t('attendance.detail.manualTitle'), style: AppText.h2),
              const SizedBox(height: 4),
              Text(row.student.name, style: AppText.bodyMuted),
              const SizedBox(height: 12),
              for (final st in AttendanceStatus.values)
                ListTile(
                  leading: Icon(st.icon, color: st.color),
                  title: Text(st.label, style: AppText.h3),
                  trailing: row.status == st && row.record != null
                      ? Icon(Icons.check, color: AppColors.wine)
                      : null,
                  onTap: () => Navigator.of(sheetContext).pop(st),
                ),
            ],
          ),
        ),
      ),
    );
    if (status != null) await cubit.markManually(row.student.id, status);
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.color});

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Text(
              ar(value),
              key: ValueKey(value),
              style: AppText.h1.copyWith(color: color),
            ),
          ),
          Text(label, style: AppText.caption),
        ],
      ),
    );
  }
}

class _StudentRowTile extends StatelessWidget {
  const _StudentRowTile({
    required this.row,
    required this.onTap,
    required this.sessionClosedOrScheduled,
  });

  final SessionRow row;
  final VoidCallback onTap;
  final bool sessionClosedOrScheduled;

  @override
  Widget build(BuildContext context) {
    final recorded = row.record != null;
    return SaleebCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          UserAvatar(
            name: row.student.name,
            imagePath: row.student.avatar,
            radius: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.student.name,
                  style: AppText.h3.copyWith(fontSize: 15),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  recorded
                      ? '${row.record!.method == 'qr' ? 'QR' : context.t('attendance.detail.manualMethod')} • ${row.record!.recordedAt.arabicTime}'
                      : row.student.displayClassName,
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          recorded
              ? StatusChip.attendance(row.status)
              : (sessionClosedOrScheduled
                    ? StatusChip(
                        label: context.t('attendance.detail.notRecorded'),
                        color: AppColors.textMuted,
                        background: AppColors.lavender,
                      )
                    : StatusChip(
                        label: context.t('attendance.detail.pending'),
                        color: AppColors.textMuted,
                        background: AppColors.lavender,
                      )),
        ],
      ),
    );
  }
}
