
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/features/notifications/data/remote_notifications_repository.dart';
import 'package:saleeb_app/features/notifications/domain/entities/app_notification.dart';
import 'package:saleeb_app/features/notifications/domain/usecases/notifications_usecases.dart';
import 'package:saleeb_app/features/notifications/presentation/bloc/notifications_bloc.dart';

import '../helpers/test_harness.dart';

Map<String, Object?> _n(String id, {String type = 'meeting', bool read = false, String? link}) => {
  'id': id,
  'type': type,
  'title': 'Title $id',
  'body': 'Body $id',
  'createdAt': '2026-12-19T08:00:00Z',
  'read': read,
  'link': link,
};

Map<String, Object?> _page(List<Map<String, Object?>> items, {bool hasNext = false}) => {
  'items': items,
  'hasNext': hasNext,
};

NotificationsBloc _bloc(RemoteNotificationsRepository repo) => NotificationsBloc(
  getNotifications: GetNotifications(repo),
  markRead: MarkNotificationRead(repo),
  markAllRead: MarkAllNotificationsRead(repo),
);

void main() {
  late FakeApi fake;
  late RemoteNotificationsRepository repo;

  setUp(() {
    fake = FakeApi();
    repo = RemoteNotificationsRepository(testDio(fake));
  });

  group('RemoteNotificationsRepository', () {
    test('getNotifications walks every page and maps the notification fields', () async {
      fake.json('GET', 'notifications', _page([
        _n('n1', type: 'meeting', link: '/events/1'),
        _n('n2', type: 'trip', read: true),
      ], hasNext: true));
      fake.json('GET', 'notifications', _page([
        _n('n3', type: 'verse'),
      ]));

      final result = await repo.getNotifications(userId: 'u1', isStudent: true);

      final items = result.valueOrNull!;
      expect(items.map((n) => n.id), ['n1', 'n2', 'n3']);
      expect(items.map((n) => n.category), [
        NotificationCategory.meeting,
        NotificationCategory.trip,
        NotificationCategory.verse,
      ]);
      expect(items.first.title, 'Title n1');
      expect(items.first.body, 'Body n1');
      expect(items.first.isRead, isFalse);
      expect(items.first.link, '/events/1');
      expect(items.first.createdAt, DateTime.utc(2026, 12, 19, 8));
      expect(items[1].isRead, isTrue);
      final requests = fake.sent('GET', 'notifications');
      expect(requests, hasLength(2));
      expect(requests[0].queryParameters, {'page': 1, 'pageSize': 100});
      expect(requests[1].queryParameters, {'page': 2, 'pageSize': 100});
    });

    test('getNotifications tolerates unknown types and missing optional fields', () async {
      fake.on(
        'GET',
        'notifications',
        (_) => FakeApi.jsonBody({
          'items': [
            {'id': 7, 'type': 'brand_new_type', 'read': false},
          ],
          'hasNext': false,
        }),
      );

      final n = (await repo.getNotifications(userId: 'u1', isStudent: false)).valueOrNull!.single;

      expect(n.id, '7');
      expect(n.category, NotificationCategory.announcement);
      expect(n.title, '');
      expect(n.body, '');
      expect(n.createdAt, DateTime.fromMillisecondsSinceEpoch(0, isUtc: true));
      expect(n.link, isNull);
      expect(n.isRead, isFalse);
    });

    test('markRead posts to the notification read endpoint', () async {
      fake.noContent('POST', 'notifications/n1/read');
      final result = await repo.markRead(userId: 'u1', id: 'n1');
      expect(result.isOk, isTrue);
      expect(fake.last('POST', 'notifications/n1/read').data, isNull);
    });

    test('markAllRead posts to notifications/read-all', () async {
      fake.noContent('POST', 'notifications/read-all');
      final result = await repo.markAllRead(userId: 'u1', isStudent: true);
      expect(result.isOk, isTrue);
      expect(fake.sent('POST', 'notifications/read-all'), hasLength(1));
    });

    test('maps server failures to domain failures', () async {
      fake.problem('GET', 'notifications', 403, 'forbidden');
      expect((await repo.getNotifications(userId: 'u1', isStudent: true)).failureOrNull, isA<UnauthorizedFailure>());

      fake.problem('POST', 'notifications/n9/read', 404, 'not_found');
      expect((await repo.markRead(userId: 'u1', id: 'n9')).failureOrNull, isA<NotFoundFailure>());

      fake.problem('POST', 'notifications/read-all', 500, 'server_error');
      expect((await repo.markAllRead(userId: 'u1', isStudent: true)).failureOrNull, isA<UnexpectedFailure>());
    });
  });

  group('NotificationsBloc', () {
    late NotificationsBloc bloc;

    setUp(() => bloc = _bloc(repo));
    tearDown(() => bloc.close());

    Future<NotificationsState> waitFor(bool Function(NotificationsState) match) => bloc.stream.firstWhere(match).timeout(const Duration(seconds: 2));

    test('started emits loading then the loaded list and computes the unread count', () async {
      fake.json('GET', 'notifications', _page([
        _n('n1', type: 'meeting'),
        _n('n2', type: 'trip', read: true),
        _n('n3', type: 'competition'),
        _n('n4', type: 'verse', read: true),
      ]));
      final seen = <NotificationsStatus>[];
      final sub = bloc.stream.listen((s) => seen.add(s.status));

      final loaded = waitFor((s) => s.status == NotificationsStatus.success);
      bloc.add(const NotificationsStarted(userId: 'u1', isStudent: true));
      final state = await loaded;

      expect(state.items, hasLength(4));
      expect(state.unreadCount, 2);
      expect(state.visible, hasLength(4));
      expect(seen.first, NotificationsStatus.loading);
      expect(seen.last, NotificationsStatus.success);
      await sub.cancel();
    });

    test('filter changes narrow the visible list by category group without new requests', () async {
      fake.json('GET', 'notifications', _page([
        _n('n1', type: 'meeting'),
        _n('n2', type: 'missed'),
        _n('n3', type: 'trip'),
        _n('n4', type: 'mass'),
        _n('n5', type: 'competition'),
        _n('n6', type: 'achievement'),
        _n('n7', type: 'verse'),
      ]));
      final loaded = waitFor((s) => s.status == NotificationsStatus.success);
      bloc.add(const NotificationsStarted(userId: 'u1', isStudent: true));
      await loaded;

      Future<NotificationsState> filter(NotificationFilter f) async {
        final next = waitFor((s) => s.filter == f);
        bloc.add(NotificationsFilterChanged(f));
        return next;
      }

      expect((await filter(NotificationFilter.meetings)).visible.map((n) => n.id), ['n1', 'n2']);
      expect((await filter(NotificationFilter.trips)).visible.map((n) => n.id), ['n3', 'n4']);
      expect((await filter(NotificationFilter.competitions)).visible.map((n) => n.id), ['n5', 'n6']);
      expect((await filter(NotificationFilter.all)).visible.map((n) => n.id), ['n1', 'n2', 'n3', 'n4', 'n5', 'n6', 'n7']);
      expect(fake.sent('GET', 'notifications'), hasLength(1));
    });

    test('opening a notification marks it read on the server and in state', () async {
      fake.json('GET', 'notifications', _page([_n('n1'), _n('n2')]));
      fake.noContent('POST', 'notifications/n1/read');
      final loaded = waitFor((s) => s.status == NotificationsStatus.success);
      bloc.add(const NotificationsStarted(userId: 'u1', isStudent: true));
      await loaded;

      final marked = waitFor((s) => s.items.firstWhere((n) => n.id == 'n1').isRead);
      bloc.add(const NotificationOpened('n1'));
      final state = await marked;

      expect(state.unreadCount, 1);
      expect(state.items.firstWhere((n) => n.id == 'n2').isRead, isFalse);
      expect(fake.sent('POST', 'notifications/n1/read'), hasLength(1));
    });

    test('mark all read calls the server once and flips every item', () async {
      fake.json('GET', 'notifications', _page([_n('n1'), _n('n2')]));
      fake.noContent('POST', 'notifications/read-all');
      final loaded = waitFor((s) => s.status == NotificationsStatus.success);
      bloc.add(const NotificationsStarted(userId: 'u1', isStudent: true));
      await loaded;

      final marked = waitFor((s) => s.items.every((n) => n.isRead));
      bloc.add(const AllNotificationsMarkedRead());
      final state = await marked;

      expect(state.unreadCount, 0);
      expect(state.items.every((n) => n.isRead), isTrue);
      expect(fake.sent('POST', 'notifications/read-all'), hasLength(1));
    });

    test('refresh reloads for the current user; before start it is a silent no-op', () async {
      bloc.add(const NotificationsRefreshed());
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(fake.requests, isEmpty);
      expect(bloc.state.status, NotificationsStatus.initial);

      fake.json('GET', 'notifications', _page([_n('n1')]));
      fake.json('GET', 'notifications', _page([_n('n1'), _n('n2', read: true)]));
      final loaded = waitFor((s) => s.status == NotificationsStatus.success);
      bloc.add(const NotificationsStarted(userId: 'u1', isStudent: true));
      await loaded;

      final refreshed = waitFor((s) => s.items.length == 2);
      bloc.add(const NotificationsRefreshed());
      final state = await refreshed;

      expect(state.status, NotificationsStatus.success);
      expect(state.unreadCount, 1);
      expect(fake.sent('GET', 'notifications'), hasLength(2));
    });

    test('a failing load surfaces the failure status', () async {
      fake.problem('GET', 'notifications', 500, 'server_error');
      final failed = waitFor((s) => s.status == NotificationsStatus.failure);
      bloc.add(const NotificationsStarted(userId: 'u1', isStudent: true));
      final state = await failed;
      expect(state.items, isEmpty);
    });

    test('reset clears the session and stops refresh/read events from hitting the API', () async {
      fake.json('GET', 'notifications', _page([_n('n1')]));
      final loaded = waitFor((s) => s.status == NotificationsStatus.success);
      bloc.add(const NotificationsStarted(userId: 'u1', isStudent: true));
      await loaded;

      final reset = waitFor((s) => s.status == NotificationsStatus.initial);
      bloc.add(const NotificationsReset());
      final state = await reset;
      expect(state.items, isEmpty);
      expect(state.filter, NotificationFilter.all);

      bloc.add(const NotificationsRefreshed());
      bloc.add(const NotificationOpened('n1'));
      bloc.add(const AllNotificationsMarkedRead());
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(fake.requests, hasLength(1), reason: 'only the initial load reached the API');
      expect(bloc.state.items, isEmpty);
    });

    test('open and mark-all before a user is started are ignored', () async {
      bloc.add(const NotificationOpened('n1'));
      bloc.add(const AllNotificationsMarkedRead());
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(fake.requests, isEmpty);
      expect(bloc.state.items, isEmpty);
    });
  });
}
