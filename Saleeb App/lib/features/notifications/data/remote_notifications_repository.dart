import 'package:dio/dio.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/notifications/domain/entities/app_notification.dart';
import 'package:saleeb_app/features/notifications/domain/repositories/notifications_repository.dart';

/// The signed-in user's notifications from `api/v1/notifications`.
/// The server decides who may see what; `userId` / `isStudent` are only part of
/// the shared interface and are never sent.
class RemoteNotificationsRepository implements NotificationsRepository {
  RemoteNotificationsRepository(this._dio);

  final Dio _dio;

  static AppNotification fromJson(Map<String, dynamic> j) => AppNotification(
    id: '${j['id']}',
    category: NotificationCategory.parse(j['type'] as String?),
    title: '${j['title'] ?? ''}',
    body: '${j['body'] ?? ''}',
    createdAt: DateTime.tryParse('${j['createdAt']}')?.toUtc() ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    isRead: j['read'] == true,
    link: j['link'] as String?,
    titleEn: '${j['titleEn'] ?? ''}',
    bodyEn: '${j['bodyEn'] ?? ''}',
  );

  @override
  Future<Result<List<AppNotification>>> getNotifications({required String userId, required bool isStudent}) async {
    try {
      final out = <AppNotification>[];
      for (var page = 1; page <= 20; page++) {
        final d = (await _dio.get<Map<String, dynamic>>('notifications', queryParameters: {'page': page, 'pageSize': 100})).data!;
        out.addAll([for (final n in (d['items'] as List)) fromJson((n as Map).cast())]);
        if (d['hasNext'] != true) break;
      }
      return Result.ok(out);
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }

  @override
  Future<Result<void>> markRead({required String userId, required String id}) async {
    try {
      await _dio.post<void>('notifications/$id/read');
      return const Result.ok(null);
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }

  @override
  Future<Result<void>> markAllRead({required String userId, required bool isStudent}) async {
    try {
      await _dio.post<void>('notifications/read-all');
      return const Result.ok(null);
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }
}
