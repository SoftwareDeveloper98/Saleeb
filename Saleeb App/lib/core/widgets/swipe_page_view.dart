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
    this.animationDuration = const Duration(milliseconds: 280),
    super.key,
  }) : assert(children.isNotEmpty),
       assert(currentIndex >= 0 && currentIndex < children.length);

  final int currentIndex;
  final ValueChanged<int> onPageChanged;
  final List<Widget> children;
  final Duration animationDuration;

  @override
  State<SwipePageView> createState() => _SwipePageViewState();
}

class _SwipePageViewState extends State<SwipePageView> {
  late final PageController _controller = PageController(
    initialPage: widget.currentIndex,
    keepPage: false,
  );
  late int _lastPageIndex = widget.currentIndex;
  bool _isAnimatingToSelection = false;
  int _animationGeneration = 0;

  @override
  void didUpdateWidget(covariant SwipePageView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentIndex == oldWidget.currentIndex) return;

    // A swipe already moved the PageView before reporting its new index. A tab
    // tap or deep link changes the selected branch first, so animate the view.
    if (widget.currentIndex != _lastPageIndex) {
      _lastPageIndex = widget.currentIndex;
      _animateTo(widget.currentIndex);
    }
  }

  void _animateTo(int index) {
    final generation = ++_animationGeneration;
    if (!_controller.hasClients) {
      _controller.jumpToPage(index);
      _isAnimatingToSelection = false;
      return;
    }

    _isAnimatingToSelection = true;
    _controller
        .animateToPage(
          index,
          duration: widget.animationDuration,
          curve: Curves.easeInOutCubic,
        )
        .whenComplete(() {
          if (mounted && generation == _animationGeneration) {
            _isAnimatingToSelection = false;
          }
        });
  }

  void _handlePageChanged(int index) {
    _lastPageIndex = index;
    if (!_isAnimatingToSelection && index != widget.currentIndex) {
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
