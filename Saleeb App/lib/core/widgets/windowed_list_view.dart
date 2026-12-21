import 'package:flutter/material.dart';

/// Scrolling list that builds its rows lazily and reveals them in batches.
///
/// For screens whose data is already in memory (admin tables, notification
/// lists): only [pageSize] rows exist in the tree at first and the next batch
/// is revealed when the user nears the end. This is **render windowing**, not
/// server pagination: the whole list was still fetched. Use `PagedListView` /
/// `PagedAsyncCubit` when the repository can return pages.
///
/// [header] widgets are always shown above the rows. Needs bounded height.
class WindowedListView<T> extends StatefulWidget {
  const WindowedListView({
    required this.items,
    required this.itemBuilder,
    this.header = const [],
    this.pageSize = 30,
    this.padding,
    this.separatorHeight = 0,
    this.empty,
    super.key,
  });

  final List<T> items;
  final Widget Function(BuildContext context, T item, int index) itemBuilder;
  final List<Widget> header;
  final int pageSize;
  final EdgeInsetsGeometry? padding;
  final double separatorHeight;
  final Widget? empty;

  @override
  State<WindowedListView<T>> createState() => _WindowedListViewState<T>();
}

class _WindowedListViewState<T> extends State<WindowedListView<T>> {
  late int _shown = widget.pageSize;

  @override
  void didUpdateWidget(covariant WindowedListView<T> old) {
    super.didUpdateWidget(old);
    // A different list (filter/search/reload) starts from the top again, but
    // the same list with an edited row keeps what the user already revealed.
    if (old.items.length != widget.items.length && widget.items.length < _shown) _shown = widget.pageSize;
  }

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis == Axis.vertical && _shown < widget.items.length && n.metrics.maxScrollExtent - n.metrics.pixels < 500) {
      setState(() => _shown = (_shown + widget.pageSize).clamp(0, widget.items.length));
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.header.length;
    final shown = _shown.clamp(0, widget.items.length);
    final emptyRow = widget.items.isEmpty && widget.empty != null ? 1 : 0;
    final more = shown < widget.items.length ? 1 : 0;
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: ListView.builder(
        padding: widget.padding,
        itemCount: h + emptyRow + shown + more,
        itemBuilder: (context, i) {
          if (i < h) return widget.header[i];
          if (emptyRow == 1 && i == h) return widget.empty!;
          final k = i - h - emptyRow;
          if (k >= shown) {
            return const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4))));
          }
          final row = widget.itemBuilder(context, widget.items[k], k);
          return widget.separatorHeight == 0 ? row : Padding(padding: EdgeInsets.only(bottom: widget.separatorHeight), child: row);
        },
      ),
    );
  }
}

/// Wraps a scroll view that is built with its own children (a grid inside a
/// `ListView`, say) and tells it how many items to show: [builder] gets the
/// count to render, which grows by [pageSize] whenever the user scrolls near
/// the end, and starts over when [signature] (query/filter) changes.
///
/// Render windowing only; the data was already fetched.
class RevealMore extends StatefulWidget {
  const RevealMore({required this.signature, required this.total, required this.builder, this.pageSize = 24, super.key});

  final String signature;
  final int total;
  final int pageSize;
  final Widget Function(BuildContext context, int shown) builder;

  @override
  State<RevealMore> createState() => _RevealMoreState();
}

class _RevealMoreState extends State<RevealMore> {
  late int _shown = widget.pageSize;
  late String _sig = widget.signature;

  @override
  Widget build(BuildContext context) {
    if (_sig != widget.signature) {
      _sig = widget.signature;
      _shown = widget.pageSize;
    }
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.metrics.axis == Axis.vertical && _shown < widget.total && n.metrics.maxScrollExtent - n.metrics.pixels < 500) {
          setState(() => _shown += widget.pageSize);
        }
        return false;
      },
      child: widget.builder(context, _shown.clamp(0, widget.total)),
    );
  }
}
