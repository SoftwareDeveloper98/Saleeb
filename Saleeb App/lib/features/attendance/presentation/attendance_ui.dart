import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/features/attendance/domain/entities/attendance_entities.dart';
import 'package:saleeb_app/features/attendance/domain/failures/attendance_failures.dart';

extension AttendanceStatusUi on AttendanceStatus {
  Color get color => switch (this) {
    AttendanceStatus.present => AppColors.success,
    AttendanceStatus.late => AppColors.warning,
    AttendanceStatus.absent => AppColors.danger,
    AttendanceStatus.excused => AppColors.info,
  };

  Color get background => switch (this) {
    AttendanceStatus.present => AppColors.successBg,
    AttendanceStatus.late => AppColors.warningBg,
    AttendanceStatus.absent => AppColors.dangerBg,
    AttendanceStatus.excused => AppColors.infoBg,
  };

  IconData get icon => switch (this) {
    AttendanceStatus.present => Icons.check_circle_rounded,
    AttendanceStatus.late => Icons.schedule_rounded,
    AttendanceStatus.absent => Icons.cancel_rounded,
    AttendanceStatus.excused => Icons.info_rounded,
  };
}

extension SessionStatusUi on SessionStatus {
  Color get color => switch (this) {
    SessionStatus.open => AppColors.success,
    SessionStatus.scheduled => AppColors.info,
    SessionStatus.closed => AppColors.textMuted,
  };
}

class StatusChip extends StatelessWidget {
  const StatusChip({
    required this.label,
    required this.color,
    required this.background,
    this.icon,
    super.key,
  });

  final String label;
  final Color color;
  final Color background;
  final IconData? icon;

  factory StatusChip.attendance(AttendanceStatus s) => StatusChip(
    label: s.label,
    color: s.color,
    background: s.background,
    icon: s.icon,
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: AppText.caption.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

/// What the result screen says for each way a scan can fail.
class FailureInfo {
  const FailureInfo(this.title, this.message, this.icon);

  final String title;
  final String message;
  final IconData icon;
}

FailureInfo attendanceFailureInfo(AttendanceFailure f) {
  FailureInfo info(String key, IconData icon) =>
      FailureInfo(tr('attendance.fail.$key.title'), tr('attendance.fail.$key.msg'), icon);
  return switch (f) {
    InvalidQrFailure() => info('invalid', Icons.qr_code_2_rounded),
    ExpiredQrFailure() => info('expired', Icons.timer_off_outlined),
    StudentNotFoundFailure() => info('student', Icons.person_off_outlined),
    SessionNotFoundFailure() => info('session', Icons.event_busy_outlined),
    SessionNotOpenFailure() => info('notOpen', Icons.lock_clock_outlined),
    DuplicateAttendanceFailure() => info('duplicate', Icons.how_to_reg_outlined),
    UnauthorizedServantFailure() => info('unauthorized', Icons.gpp_bad_outlined),
    StudentNotInClassFailure() => info('notInClass', Icons.groups_outlined),
  };
}
