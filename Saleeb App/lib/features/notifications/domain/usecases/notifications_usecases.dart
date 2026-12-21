import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/notifications/domain/entities/app_notification.dart';
import 'package:saleeb_app/features/notifications/domain/repositories/notifications_repository.dart';

class GetNotifications {
  const GetNotifications(this._repository);

  final NotificationsRepository _repository;

  Future<Result<List<AppNotification>>> call({
    required String userId,
    required bool isStudent,
  }) => _repository.getNotifications(userId: userId, isStudent: isStudent);
}

class MarkNotificationRead {
  const MarkNotificationRead(this._repository);

  final NotificationsRepository _repository;

  Future<Result<void>> call({required String userId, required String id}) =>
      _repository.markRead(userId: userId, id: id);
}

class MarkAllNotificationsRead {
  const MarkAllNotificationsRead(this._repository);

  final NotificationsRepository _repository;

  Future<Result<void>> call({
    required String userId,
    required bool isStudent,
  }) => _repository.markAllRead(userId: userId, isStudent: isStudent);
}
