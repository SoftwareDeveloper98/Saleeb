import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/notifications/domain/entities/app_notification.dart';

/// Notifications contract. Prepared for Firebase Cloud Messaging: a future
/// implementation merges pushed messages into the same list.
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
