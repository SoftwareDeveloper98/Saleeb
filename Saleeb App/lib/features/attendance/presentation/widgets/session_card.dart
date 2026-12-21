import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/utils/arabic.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/features/attendance/domain/entities/attendance_entities.dart';
import 'package:saleeb_app/features/attendance/presentation/attendance_ui.dart';

class SessionCard extends StatelessWidget {
  const SessionCard({required this.session, required this.onTap, super.key});

  final AttendanceSession session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = session;
    return SaleebCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.event_rounded, color: AppColors.wine),
              const SizedBox(width: 8),
              Expanded(child: Text(s.displayTitle, style: AppText.h3)),
              StatusChip(
                label: s.status.label,
                color: s.status.color,
                background: s.status.color.withValues(alpha: 0.14),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${s.scheduledAt.arabicDayMonth} • ${s.scheduledAt.arabicTime}',
            style: AppText.bodyMuted,
          ),
          Text(s.displayClassName, style: AppText.caption),
          const SizedBox(height: 10),
          Row(
            children: [
              _Count(
                label: AttendanceStatus.present.label,
                value: s.presentCount,
                color: AppColors.success,
              ),
              _Count(
                label: AttendanceStatus.late.label,
                value: s.lateCount,
                color: AppColors.warning,
              ),
              _Count(
                label: AttendanceStatus.excused.label,
                value: s.excusedCount,
                color: AppColors.info,
              ),
              _Count(
                label: AttendanceStatus.absent.label,
                value: s.status == SessionStatus.scheduled ? 0 : s.absentCount,
                color: AppColors.danger,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.label, required this.value, required this.color});

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(ar(value), style: AppText.h2.copyWith(color: color)),
          Text(label, style: AppText.caption),
        ],
      ),
    );
  }
}
