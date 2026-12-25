import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/utils/arabic.dart';
import 'package:saleeb_app/core/widgets/animated_result_icon.dart';
import 'package:saleeb_app/core/widgets/app_background.dart';
import 'package:saleeb_app/core/widgets/celebration.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/stafro_chip.dart';
import 'package:saleeb_app/core/widgets/user_avatar.dart';
import 'package:saleeb_app/features/attendance/domain/entities/attendance_entities.dart';
import 'package:saleeb_app/features/attendance/domain/entities/scan_outcome.dart';
import 'package:saleeb_app/features/attendance/domain/failures/attendance_failures.dart';
import 'package:saleeb_app/features/attendance/presentation/attendance_ui.dart';

/// Success / failure screen after a scan. Pops `true` to scan another student.
class ScanResultPage extends StatelessWidget {
  const ScanResultPage({required this.outcome, super.key});

  final ScanOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final success = outcome.success;
    final failure = outcome.failure;
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: AppBackground(
        child: Stack(
          children: [
            SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 28, 22, 24),
                children: [
                  if (success != null)
                    ..._success(context, success)
                  else
                    ..._failure(context, failure!),
                ],
              ),
            ),
            if (success != null) const CelebrationLayer(),
          ],
        ),
      ),
    );
  }

  List<Widget> _success(BuildContext context, ScanSuccess s) {
    final late = s.record.status == AttendanceStatus.late;
    return [
      Center(
        child: AnimatedResultIcon(
          success: true,
          color: late ? AppColors.warning : AppColors.success,
        ),
      ),
      const SizedBox(height: 16),
      Text(
        late
            ? context.t('attendance.result.lateTitle')
            : context.t('attendance.result.presentTitle'),
        style: AppText.h1.copyWith(
          color: late ? AppColors.warning : AppColors.success,
        ),
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 4),
      Text(
        context.t('attendance.result.presentSub'),
        style: AppText.bodyMuted,
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 20),
      SaleebCard(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            UserAvatar(
              name: s.student.name,
              imagePath: s.student.avatar,
              radius: 40,
            ),
            const SizedBox(height: 10),
            Text(
              s.student.name,
              style: AppText.h1,
              textAlign: TextAlign.center,
            ),
            Text(
              '${s.student.displayGradeName} • ${s.student.displayClassName}',
              style: AppText.bodyMuted,
            ),
            const Divider(height: 28),
            _InfoRow(
              icon: Icons.event_rounded,
              label: context.t('attendance.result.meeting'),
              value: s.session.displayTitle,
            ),
            _InfoRow(
              icon: Icons.access_time_rounded,
              label: context.t('attendance.result.time'),
              value: s.record.recordedAt.arabicTime,
            ),
            _InfoRow(
              icon: Icons.flag_outlined,
              label: context.t('attendance.result.status'),
              value: s.record.status.label,
            ),
            const SizedBox(height: 10),
            if (s.pointsAwarded > 0) StafroChip(amount: s.pointsAwarded),
          ],
        ),
      ),
      const SizedBox(height: 22),
      PrimaryButton(
        label: context.t('attendance.result.scanAnother'),
        icon: Icons.qr_code_scanner_rounded,
        onPressed: () => context.pop(true),
      ),
      const SizedBox(height: 10),
      SecondaryButton(label: context.t('attendance.result.done'), onPressed: () => context.pop(false)),
    ];
  }

  List<Widget> _failure(BuildContext context, AttendanceFailure f) {
    final info = attendanceFailureInfo(f);
    final duplicate = f is DuplicateAttendanceFailure ? f : null;
    final color = duplicate != null ? AppColors.warning : AppColors.danger;
    return [
      Center(child: AnimatedResultIcon(success: false, color: color)),
      const SizedBox(height: 16),
      Text(
        info.title,
        style: AppText.h1.copyWith(color: color),
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 6),
      Text(info.message, style: AppText.body, textAlign: TextAlign.center),
      if (duplicate != null) ...[
        const SizedBox(height: 18),
        SaleebCard(
          child: Row(
            children: [
              UserAvatar(
                name: duplicate.student.name,
                imagePath: duplicate.student.avatar,
                radius: 26,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(duplicate.student.name, style: AppText.h3),
                    Text(
                      context.t('attendance.result.duplicateLine', {
                        'status': duplicate.record.status.label,
                        'time': duplicate.record.recordedAt.arabicTime,
                      }),
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 26),
      PrimaryButton(
        label: context.t('attendance.result.tryAnother'),
        icon: Icons.qr_code_scanner_rounded,
        onPressed: () => context.pop(true),
      ),
      const SizedBox(height: 10),
      SecondaryButton(
        label: context.t('attendance.result.backToSession'),
        onPressed: () => context.pop(false),
      ),
    ];
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.wine),
          const SizedBox(width: 8),
          Expanded(child: Text(label, style: AppText.bodyMuted)),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppText.h3.copyWith(fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }
}
