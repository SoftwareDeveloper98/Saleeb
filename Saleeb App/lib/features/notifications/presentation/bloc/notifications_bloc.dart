import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/features/notifications/domain/entities/app_notification.dart';
import 'package:saleeb_app/features/notifications/domain/usecases/notifications_usecases.dart';

enum NotificationsStatus { initial, loading, success, failure }

sealed class NotificationsEvent extends Equatable {
  const NotificationsEvent();

  @override
  List<Object?> get props => const [];
}

/// Starts (or restarts for another account) the notifications of a user.
final class NotificationsStarted extends NotificationsEvent {
  const NotificationsStarted({required this.userId, required this.isStudent});

  final String userId;
  final bool isStudent;

  @override
  List<Object?> get props => [userId, isStudent];
}

/// Reloads for the current user (pull to refresh / retry).
final class NotificationsRefreshed extends NotificationsEvent {
  const NotificationsRefreshed();
}

/// Clears everything (sign out).
final class NotificationsReset extends NotificationsEvent {
  const NotificationsReset();
}

final class NotificationsFilterChanged extends NotificationsEvent {
  const NotificationsFilterChanged(this.filter);

  final NotificationFilter filter;

  @override
  List<Object?> get props => [filter];
}

final class NotificationOpened extends NotificationsEvent {
  const NotificationOpened(this.id);

  final String id;

  @override
  List<Object?> get props => [id];
}

final class AllNotificationsMarkedRead extends NotificationsEvent {
  const AllNotificationsMarkedRead();
}

class NotificationsState extends Equatable {
  const NotificationsState({
    this.status = NotificationsStatus.initial,
    this.items = const [],
    this.filter = NotificationFilter.all,
  });

  final NotificationsStatus status;
  final List<AppNotification> items;
  final NotificationFilter filter;

  int get unreadCount => items.where((n) => !n.isRead).length;

  List<AppNotification> get visible => filter == NotificationFilter.all
      ? items
      : items.where((n) => n.category.filter == filter).toList();

  NotificationsState copyWith({
    NotificationsStatus? status,
    List<AppNotification>? items,
    NotificationFilter? filter,
  }) => NotificationsState(
    status: status ?? this.status,
    items: items ?? this.items,
    filter: filter ?? this.filter,
  );

  @override
  List<Object?> get props => [status, items, filter];
}

/// Lives at the shell level so the unread badge stays in sync everywhere.
class NotificationsBloc extends Bloc<NotificationsEvent, NotificationsState> {
  NotificationsBloc({
    required GetNotifications getNotifications,
    required this._markRead,
    required this._markAllRead,
  }) : _get = getNotifications,
       super(const NotificationsState()) {
    on<NotificationsStarted>(_onStarted);
    on<NotificationsRefreshed>(_onRefreshed);
    on<NotificationsReset>((e, emit) {
      _userId = null;
      emit(const NotificationsState());
    });
    on<NotificationsFilterChanged>(
      (e, emit) => emit(state.copyWith(filter: e.filter)),
    );
    on<NotificationOpened>(_onOpened);
    on<AllNotificationsMarkedRead>(_onAllRead);
  }

  String? _userId;
  bool _isStudent = true;
  final GetNotifications _get;
  final MarkNotificationRead _markRead;
  final MarkAllNotificationsRead _markAllRead;

  Future<void> _onStarted(
    NotificationsStarted e,
    Emitter<NotificationsState> emit,
  ) async {
    _userId = e.userId;
    _isStudent = e.isStudent;
    emit(const NotificationsState(status: NotificationsStatus.loading));
    await _load(emit);
  }

  Future<void> _onRefreshed(
    NotificationsRefreshed e,
    Emitter<NotificationsState> emit,
  ) async {
    if (_userId == null) return;
    await _load(emit);
  }

  Future<void> _load(Emitter<NotificationsState> emit) async {
    final result = await _get(userId: _userId!, isStudent: _isStudent);
    result.fold(
      onFailure: (_) =>
          emit(state.copyWith(status: NotificationsStatus.failure)),
      onSuccess: (items) => emit(
        state.copyWith(status: NotificationsStatus.success, items: items),
      ),
    );
  }

  Future<void> _onOpened(
    NotificationOpened e,
    Emitter<NotificationsState> emit,
  ) async {
    final userId = _userId;
    if (userId == null) return;
    await _markRead(userId: userId, id: e.id);
    emit(
      state.copyWith(
        items: [
          for (final n in state.items)
            n.id == e.id ? n.copyWith(isRead: true) : n,
        ],
      ),
    );
  }

  Future<void> _onAllRead(
    AllNotificationsMarkedRead e,
    Emitter<NotificationsState> emit,
  ) async {
    final userId = _userId;
    if (userId == null) return;
    await _markAllRead(userId: userId, isStudent: _isStudent);
    emit(
      state.copyWith(
        items: [for (final n in state.items) n.copyWith(isRead: true)],
      ),
    );
  }
}
