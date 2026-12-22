import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/network/api_error.dart' show ApiUnsupportedFailure;
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/core/widgets/state_views.dart';

enum LoadStatus { initial, loading, success, failure }

/// Generic screen state: initial, loading, success, empty (decided by the
/// view), error, unauthorized and offline are all representable.
class AsyncState<T> extends Equatable {
  const AsyncState({
    this.status = LoadStatus.initial,
    this.data,
    this.failure,
    this.busy = false,
  });

  final LoadStatus status;
  final T? data;
  final Failure? failure;

  /// A mutation (post, send, ...) is in flight; the data stays on screen.
  final bool busy;

  AsyncState<T> copyWith({
    LoadStatus? status,
    T? data,
    Failure? failure,
    bool? busy,
    bool clearFailure = false,
  }) => AsyncState<T>(
    status: status ?? this.status,
    data: data ?? this.data,
    failure: clearFailure ? null : (failure ?? this.failure),
    busy: busy ?? this.busy,
  );

  @override
  List<Object?> get props => [status, data, failure, busy];
}

/// Base cubit for "load something, show it, mutate it" screens.
abstract class AsyncCubit<T> extends Cubit<AsyncState<T>> {
  AsyncCubit() : super(const AsyncState());

  Future<Result<T>> fetch();

  Future<void> load() async {
    emit(state.copyWith(status: LoadStatus.loading, clearFailure: true));
    final result = await fetch();
    if (isClosed) return;
    result.fold(
      onFailure: (f) =>
          emit(state.copyWith(status: LoadStatus.failure, failure: f)),
      onSuccess: (d) => emit(
        AsyncState<T>(status: LoadStatus.success, data: d),
      ),
    );
  }

  /// Runs a mutation, then reloads. Returns the failure, if any.
  Future<Failure?> mutate(Future<Result<Object?>> Function() action) async {
    emit(state.copyWith(busy: true));
    final result = await action();
    if (isClosed) return null;
    final failure = result.failureOrNull;
    if (failure == null) {
      final fresh = await fetch();
      if (isClosed) return null;
      fresh.fold(
        onFailure: (f) => emit(state.copyWith(busy: false, failure: f)),
        onSuccess: (d) =>
            emit(AsyncState<T>(status: LoadStatus.success, data: d)),
      );
    } else {
      emit(state.copyWith(busy: false));
    }
    return failure;
  }
}

/// Renders every state of an [AsyncCubit]: loading skeleton, error / offline /
/// unauthorized with retry, empty, and the data.
class AsyncView<C extends AsyncCubit<T>, T> extends StatelessWidget {
  const AsyncView({
    required this.builder,
    this.isEmpty,
    this.emptyTitle,
    this.emptyMessage,
    this.emptyIcon = Icons.inbox_outlined,
    this.skeletonCount = 4,
    super.key,
  });

  final Widget Function(BuildContext context, T data, bool busy) builder;
  final bool Function(T data)? isEmpty;
  final String? emptyTitle;
  final String? emptyMessage;
  final IconData emptyIcon;
  final int skeletonCount;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<C, AsyncState<T>>(
      builder: (context, state) {
        switch (state.status) {
          case LoadStatus.initial:
          case LoadStatus.loading:
            return Padding(
              padding: const EdgeInsets.all(16),
              child: SkeletonList(count: skeletonCount, itemHeight: 84),
            );
          case LoadStatus.failure:
            return failureView(
              context,
              state.failure,
              () => context.read<C>().load(),
            );
          case LoadStatus.success:
            final data = state.data as T;
            if (isEmpty?.call(data) ?? false) {
              return EmptyState(
                title: emptyTitle ?? context.t('state.empty'),
                message: emptyMessage,
                icon: emptyIcon,
              );
            }
            return builder(context, data, state.busy);
        }
      },
    );
  }
}

/// Maps a [Failure] to a retryable, localized view.
Widget failureView(BuildContext context, Failure? f, VoidCallback onRetry) {
  final (icon, titleKey, msgKey) = switch (f) {
    NetworkFailure() => (
      Icons.wifi_off_rounded,
      'state.offline',
      'state.offlineMsg',
    ),
    UnauthorizedFailure() => (
      Icons.lock_outline_rounded,
      'state.unauthorized',
      'state.unauthorizedMsg',
    ),
    InteractionDisabledFailure() => (
      Icons.lock_outline_rounded,
      'state.unauthorized',
      'community.interactionDisabled',
    ),
    NotFoundFailure() => (
      Icons.search_off_rounded,
      'state.notFound',
      'state.notFoundMsg',
    ),
    ContentMissingFailure(:final what) => (
      Icons.menu_book_outlined,
      'content.missing',
      'content.missing.$what',
    ),
    ApiUnsupportedFailure() => (
      Icons.construction_rounded,
      'state.unsupported',
      'state.unsupportedMsg',
    ),
    _ => (Icons.cloud_off_outlined, 'state.error', 'state.errorMsg'),
  };
  return EmptyState(
    icon: icon,
    title: context.t(titleKey),
    message: context.t(msgKey),
    actionLabel: f is UnauthorizedFailure || f is InteractionDisabledFailure || f is ApiUnsupportedFailure ? null : context.t('common.retry'),
    onAction: f is UnauthorizedFailure || f is InteractionDisabledFailure || f is ApiUnsupportedFailure ? null : onRetry,
  );
}
