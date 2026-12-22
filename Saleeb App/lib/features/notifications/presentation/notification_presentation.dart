import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/features/notifications/domain/entities/app_notification.dart';

extension NotificationCategoryUi on NotificationCategory {
  IconData get icon => switch (this) {
    NotificationCategory.verse => Icons.wb_sunny_outlined,
    NotificationCategory.meeting => Icons.event_available_outlined,
    NotificationCategory.missed => Icons.favorite_rounded,
    NotificationCategory.birthday => Icons.cake_outlined,
    NotificationCategory.trip => Icons.directions_bus_outlined,
    NotificationCategory.mass => Icons.church_outlined,
    NotificationCategory.competition => Icons.emoji_events_outlined,
    NotificationCategory.points => Icons.stars_rounded,
    NotificationCategory.achievement => Icons.military_tech_outlined,
    NotificationCategory.footballResult => Icons.sports_soccer_rounded,
    NotificationCategory.announcement => Icons.campaign_outlined,
  };

  String get label => tr('notif.cat.$name');

  Color get tint => switch (this) {
    NotificationCategory.missed ||
    NotificationCategory.birthday => AppColors.wine,
    NotificationCategory.points ||
    NotificationCategory.achievement => AppColors.warning,
    NotificationCategory.competition ||
    NotificationCategory.footballResult => AppColors.purple,
    _ => AppColors.wine,
  };
}

extension NotificationFilterUi on NotificationFilter {
  String get label => tr('notif.filter.$name');
}
