import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/performance/paging.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/core/widgets/state_views.dart';

/// Infinite-scroll list over a [PagedController].
///
/// * first load → skeleton, empty → [empty], failure → error + retry,
/// * near the end → loads the next page (once; the controller de-duplicates),
/// * bottom spinner while loading more, inline "retry" if a page fails,
/// * pull-to-refresh keeps the rows visible while it refetches.
///
/// It needs bounded height (put it in `Expanded`, a `Scaffold` body, or a
/// sized box), like any scrolling list. Not for use inside another scroller.
class PagedListView<T> extends StatefulWidget {
  const PagedListView({
    required this.controller,
    required this.itemBuilder,
    this.padding = const EdgeInsets.fromLTRB(16, 12, 16, 24),
    this.separatorHeight = 10,
    this.empty,
    this.header,
    this.prefetchExtent = 360,
    this.skeletonHeight = 84,
    super.key,
  });

  final PagedController<T> controller;
  final Widget Function(BuildContext context, T item, int index) itemBuilder;
  final EdgeInsets padding;
  final double separatorHeight;
  final Widget? empty;
  final Widget? header;
  final double prefetchExtent;
  final double skeletonHeight;

  @override
  State<PagedListView<T>> createState() => _PagedListViewState<T>();
}

class _PagedListViewState<T> extends State<PagedListView<T>> {
  final _scroll = ScrollController();

  PagedController<T> get c => widget.controller;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    c.addListener(_afterChange);
    if (c.status == PagedStatus.idle) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && c.status == PagedStatus.idle) c.loadFirst();
      });
    }
  }

  @override
  void didUpdateWidget(covariant PagedListView<T> old) {
    super.didUpdateWidget(old);
    if (old.controller != c) {
      old.controller.removeListener(_afterChange);
      c.addListener(_afterChange);
      if (c.status == PagedStatus.idle) c.loadFirst();
    }
  }

  @override
  void dispose() {
    c.removeListener(_afterChange);
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final p = _scroll.position;
    if (p.maxScrollExtent - p.pixels <= widget.prefetchExtent) c.loadMore();
  }

  /// A page that does not fill the viewport must keep loading by itself.
  void _afterChange() {
    if (c.status != PagedStatus.ready || !c.hasMore) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      if (_scroll.position.maxScrollExtent <= widget.prefetchExtent) c.loadMore();
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        if (c.isFirstLoading || c.status == PagedStatus.idle) {
          return SkeletonList(itemHeight: widget.skeletonHeight);
        }
        if (c.status == PagedStatus.error && c.length == 0) {
          return ErrorState(message: context.t('perf.loadFailed'), onRetry: c.retry);
        }
        if (c.isEmpty) {
          return RefreshIndicator(
            onRefresh: c.refresh,
            child: ListView(physics: const AlwaysScrollableScrollPhysics(), children: [ConstrainedBox(constraints: const BoxConstraints(minHeight: 280), child: widget.empty ?? EmptyState(title: context.t('perf.empty')))]),
          );
        }
        final hasHeader = widget.header != null;
        final showFooter = c.hasMore || c.status == PagedStatus.moreError;
        return RefreshIndicator(
          onRefresh: c.refresh,
          child: Column(
            children: [
              if (c.status == PagedStatus.error) _Banner(text: context.t('perf.refreshFailed'), onRetry: c.retry),
              Expanded(
                child: ListView.separated(
                  controller: _scroll,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: widget.padding,
                  itemCount: c.length + (hasHeader ? 1 : 0) + (showFooter ? 1 : 0),
                  separatorBuilder: (_, _) => SizedBox(height: widget.separatorHeight),
                  itemBuilder: (context, i) {
                    if (hasHeader && i == 0) return widget.header!;
                    final idx = i - (hasHeader ? 1 : 0);
                    if (idx >= c.length) return _Footer(failed: c.status == PagedStatus.moreError, onRetry: c.loadMore);
                    return RepaintBoundary(child: widget.itemBuilder(context, c.itemAt(idx), idx));
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.failed, required this.onRetry});

  final bool failed;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (failed) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Center(child: TextButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: Text(context.t('perf.pageFailed')))),
      );
    }
    return const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4))));
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.text, required this.onRetry});

  final String text;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        color: AppColors.lavender,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Row(children: [
          const Icon(Icons.cloud_off_outlined, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: AppText.bodyMuted)),
          TextButton(onPressed: onRetry, child: Text(context.t('perf.retry'))),
        ]),
      );
}

/// Search box that feeds [PagedController.setQuery] (debounced there).
class PagedSearchField<T> extends StatefulWidget {
  const PagedSearchField({required this.controller, this.hint, super.key});

  final PagedController<T> controller;
  final String? hint;

  @override
  State<PagedSearchField<T>> createState() => _PagedSearchFieldState<T>();
}

class _PagedSearchFieldState<T> extends State<PagedSearchField<T>> {
  late final _text = TextEditingController(text: widget.controller.request.query);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: TextField(
          controller: _text,
          onChanged: widget.controller.setQuery,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: widget.hint ?? context.t('perf.search'),
            suffixIcon: IconButton(icon: const Icon(Icons.close), onPressed: () { _text.clear(); widget.controller.setQuery(''); }),
          ),
        ),
      );
}
