import 'package:equatable/equatable.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';

enum NotificationCategory {
  verse,
  meeting,
  missed,
  birthday,
  trip,
  mass,
  competition,
  points,
  achievement,
  footballResult,
  announcement;

  static NotificationCategory parse(String? value) => NotificationCategory
      .values
      .firstWhere((c) => c.name == value, orElse: () => announcement);

  /// Which filter tab shows this category (besides "all").
  NotificationFilter get filter => switch (this) {
    meeting || missed || announcement => NotificationFilter.meetings,
    trip || mass => NotificationFilter.trips,
    competition || points || achievement || footballResult => NotificationFilter.competitions,
    verse || birthday => NotificationFilter.all,
  };
}

/// The tabs of the notifications screen (as in the reference).
enum NotificationFilter { all, meetings, trips, competitions }

class AppNotification extends Equatable {
  const AppNotification({
    required this.id,
    required this.category,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.isRead,
    this.link,
    this.titleEn = '',
    this.bodyEn = '',
  });

  final String id;
  final NotificationCategory category;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool isRead;

  /// English copy (additive API fields); empty falls back to [title]/[body].
  final String titleEn;
  final String bodyEn;

  /// In-app deep link (path or full URL) opened when the notification is tapped.
  final String? link;

  String get displayTitle => localizeDigits(localizedText(title, titleEn));
  String get displayBody => localizeDigits(localizedText(body, bodyEn));

  AppNotification copyWith({bool? isRead}) => AppNotification(
    id: id,
    category: category,
    title: title,
    body: body,
    createdAt: createdAt,
    isRead: isRead ?? this.isRead,
    link: link,
    titleEn: titleEn,
    bodyEn: bodyEn,
  );

  @override
  List<Object?> get props => [id, category, title, body, createdAt, isRead];
}
