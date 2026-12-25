import 'package:flutter/material.dart';

/// A horizontally swipeable page set that stays in sync with an external tab
/// selection (for example, a bottom navigation bar).
///
/// The page children are kept alive so nested Navigators retain their own route
/// stacks when the user swipes between sections.
class SwipePageView extends StatefulWidget {
  const SwipePageView({
    required this.currentIndex,
    required this.onPageChanged,
    required this.children,
    super.key,
  }) : assert(children.length > 0),
       assert(currentIndex >= 0 && currentIndex < children.length);

  final int currentIndex;
  final ValueChanged<int> onPageChanged;
  final List<Widget> children;

  @override
  State<SwipePageView> createState() => _SwipePageViewState();
}

class _SwipePageViewState extends State<SwipePageView> {
  late final PageController _controller = PageController(
    initialPage: widget.currentIndex,
    keepPage: false,
  );
  late int _lastPageIndex;

  @override
  void initState() {
    super.initState();
    // Initialize eagerly: a lazy `late` initializer first read inside
    // `didUpdateWidget` would capture the already-updated `widget.currentIndex`
    // and skip the external-selection jump.
    _lastPageIndex = widget.currentIndex;
  }

  @override
  void didUpdateWidget(covariant SwipePageView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentIndex == oldWidget.currentIndex) return;

    // A swipe already moved the PageView before reporting its new index. A tab
    // tap or deep link changes the selected branch first, so jump to it.
    if (widget.currentIndex != _lastPageIndex) {
      _lastPageIndex = widget.currentIndex;
      _jumpToSelection(widget.currentIndex);
    }
  }

  void _jumpToSelection(int index) {
    // Bottom-navigation and deep-link selections should switch directly rather
    // than animating through every intermediate tab. Those pages can be
    // expensive to initialize (notably video and dashboard branches), making a
    // far tab feel unresponsive. The user can still swipe between adjacent
    // branches with the PageView gesture.
    _controller.jumpToPage(index);
  }

  void _handlePageChanged(int index) {
    _lastPageIndex = index;
    if (index != widget.currentIndex) {
      widget.onPageChanged(index);
    }
  }

  bool _handleScrollEnd(ScrollEndNotification notification) {
    if (notification.depth != 0 || !_controller.hasClients) return false;

    final page = _controller.page;
    if (page == null) return false;
    final settledIndex = page.round();
    if (settledIndex != widget.currentIndex) {
      _lastPageIndex = settledIndex;
      widget.onPageChanged(settledIndex);
    }
    return false;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollEndNotification>(
      onNotification: _handleScrollEnd,
      child: PageView(
        key: const Key('swipe-page-view'),
        controller: _controller,
        pageSnapping: true,
        allowImplicitScrolling: true,
        physics: const PageScrollPhysics(parent: BouncingScrollPhysics()),
        onPageChanged: _handlePageChanged,
        children: [
          for (var index = 0; index < widget.children.length; index++)
            _KeepAlivePage(
              key: ValueKey<int>(index),
              child: TickerMode(
                enabled: index == widget.currentIndex,
                child: widget.children[index],
              ),
            ),
        ],
      ),
    );
  }
}

class _KeepAlivePage extends StatefulWidget {
  const _KeepAlivePage({required this.child, super.key});

  final Widget child;

  @override
  State<_KeepAlivePage> createState() => _KeepAlivePageState();
}

class _KeepAlivePageState extends State<_KeepAlivePage>
    with AutomaticKeepAliveClientMixin<_KeepAlivePage> {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
