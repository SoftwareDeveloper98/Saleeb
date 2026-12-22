import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/notifications/domain/entities/app_notification.dart';

/// In-app inbox contract. FCM is a separate delivery/refresh channel; the
/// backend inbox remains the source of truth for notification content.
abstract interface class NotificationsRepository {
  Future<Result<List<AppNotification>>> getNotifications({
    required String userId,
    required bool isStudent,
  });

  Future<Result<void>> markRead({required String userId, required String id});

  Future<Result<void>> markAllRead({
    required String userId,
    required bool isStudent,
  });
}
