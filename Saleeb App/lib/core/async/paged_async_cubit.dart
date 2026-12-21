import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/core/async/async_state.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/performance/paging.dart';
import 'package:saleeb_app/core/performance/session_scope.dart';
import 'package:saleeb_app/core/result/result.dart';

/// State of the "load more" footer of a [PagedAsyncCubit].
enum MoreStatus { idle, loading, failed }

/// An [AsyncCubit] whose list loads page by page.
///
/// * `load()` fetches the first page; `loadMore()` appends the next one.
/// * `mutate()` (react, delete, edit...) refetches **as deep as the user has
///   already scrolled**, so a reaction never collapses the list.
/// * Duplicate `loadMore` calls are ignored; duplicates by [idOf] are dropped.
/// * A response that arrives after a reload, a close or a logout is dropped.
///
/// Real servers implement [fetchPage] with `limit` + `cursor`/`page`. The mocks
/// slice an in-memory list and say so (`PageSource.mock`).
abstract class PagedAsyncCubit<I> extends AsyncCubit<List<I>> {
  PagedAsyncCubit({this.pageSize = 20});

  /// Set once at start-up (injection container) so cubits stay decoupled.
  static SessionScope? scope;

  final int pageSize;

  /// Hard cap for a refetch after a mutation (never reload thousands at once).
  static const maxDepth = 200;

  Future<Result<PageResult<I>>> fetchPage(PageRequest request);

  String idOf(I item);

  final ValueNotifier<MoreStatus> more = ValueNotifier(MoreStatus.idle);
  String? _cursor;
  bool hasMore = false;
  int? total;
  PageSource? source;
  int _epoch = 0;
  int _page = 2;

  @override
  Future<Result<List<I>>> fetch() async {
    final epoch = ++_epoch;
    final token = scope?.token;
    final depth = math.min(maxDepth, math.max(pageSize, state.data?.length ?? 0));
    final r = await fetchPage(PageRequest(size: depth));
    if (epoch != _epoch || (scope != null && token != null && !scope!.isCurrent(token))) {
      return const Result.err(UnexpectedFailure('stale'));
    }
    return r.fold(
      onFailure: (f) => Result.err(f),
      onSuccess: (p) {
        _cursor = p.nextCursor;
        _page = (p.items.length / pageSize).ceil() + 1;
        hasMore = p.hasMore;
        total = p.total;
        source = p.source;
        more.value = MoreStatus.idle;
        return Result.ok(_dedupe(p.items));
      },
    );
  }

  List<I> _dedupe(Iterable<I> items) {
    final seen = <String>{};
    return [for (final i in items) if (seen.add(idOf(i))) i];
  }

  Future<void> loadMore() async {
    final current = state.data;
    if (isClosed || current == null || !hasMore || more.value == MoreStatus.loading || state.status != LoadStatus.success) return;
    final epoch = _epoch;
    final token = scope?.token;
    more.value = MoreStatus.loading;
    final r = await fetchPage(PageRequest(size: pageSize, cursor: _cursor, page: _page));
    if (isClosed || epoch != _epoch || (scope != null && token != null && !scope!.isCurrent(token))) return;
    r.fold(
      onFailure: (_) => more.value = MoreStatus.failed,
      onSuccess: (p) {
        final have = {for (final i in current) idOf(i)};
        final merged = [...current, for (final i in p.items) if (have.add(idOf(i))) i];
        _cursor = p.nextCursor;
        _page++;
        hasMore = p.hasMore && p.items.isNotEmpty;
        total = p.total ?? total;
        more.value = MoreStatus.idle;
        emit(AsyncState<List<I>>(status: LoadStatus.success, data: merged));
      },
    );
  }

  @override
  Future<void> close() {
    _epoch++;
    more.dispose();
    return super.close();
  }
}

/// Calls `loadMore` on the nearest [PagedAsyncCubit] when the user nears the end.
class LoadMoreOnScroll<C extends PagedAsyncCubit<I>, I> extends StatelessWidget {
  const LoadMoreOnScroll({required this.child, this.extent = 400, super.key});

  final Widget child;
  final double extent;

  @override
  Widget build(BuildContext context) => NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.axis == Axis.vertical && n.metrics.maxScrollExtent - n.metrics.pixels < extent) context.read<C>().loadMore();
          return false;
        },
        child: child,
      );
}

/// Bottom of a paged list: spinner while loading more, retry if it failed,
/// nothing when everything is shown.
class PagedFooter<C extends PagedAsyncCubit<I>, I> extends StatelessWidget {
  const PagedFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.read<C>();
    return ValueListenableBuilder<MoreStatus>(
      valueListenable: c.more,
      builder: (context, s, _) {
        if (!c.hasMore && s == MoreStatus.idle) return const SizedBox.shrink();
        if (s == MoreStatus.failed) {
          return Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Center(child: TextButton.icon(onPressed: c.loadMore, icon: const Icon(Icons.refresh), label: Text(context.t('perf.pageFailed')))));
        }
        return const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4))));
      },
    );
  }
}
