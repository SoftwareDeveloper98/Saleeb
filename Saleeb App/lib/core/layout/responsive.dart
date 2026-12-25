import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:saleeb_app/core/theme/app_design.dart';

/// Shared breakpoints for phones, tablets and desktop/web layouts.
abstract final class SaleebBreakpoints {
  static const double compact = 600;
  static const double medium = 840;
  static const double expanded = 1200;
  static const double wide = 1600;
}

extension SaleebResponsiveContext on BuildContext {
  double get viewportWidth => MediaQuery.sizeOf(this).width;
  double get viewportHeight => MediaQuery.sizeOf(this).height;
  bool get isCompact => viewportWidth < SaleebBreakpoints.compact;
  bool get isMedium => viewportWidth >= SaleebBreakpoints.compact && viewportWidth < SaleebBreakpoints.expanded;
  bool get isExpanded => viewportWidth >= SaleebBreakpoints.expanded;

  /// Grid count that grows with the actual available width instead of assuming
  /// a device type. Use the local constraints width for nested panels.
  int gridColumns({double minTileWidth = 280, int maxColumns = 4}) {
    final width = viewportWidth;
    return (width / minTileWidth).floor().clamp(1, maxColumns).toInt();
  }

  double pageGutter({
    double compact = AppSpace.page,
    double medium = AppSpace.xl,
    double expanded = AppSpace.xxl,
  }) {
    final width = viewportWidth;
    if (width < SaleebBreakpoints.compact) return compact;
    if (width < SaleebBreakpoints.expanded) return medium;
    return expanded;
  }
}

/// Keeps the routed app readable on ultrawide monitors while using all space
/// on mobile and tablets. Unlike per-page fixed widths, this never forces a
/// minimum width and therefore cannot overflow a narrow viewport.
class ResponsiveViewport extends StatelessWidget {
  const ResponsiveViewport({required this.child, this.maxWidth = 1440, super.key});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final availableWidth = constraints.hasBoundedWidth ? constraints.maxWidth : MediaQuery.sizeOf(context).width;
      return Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: math.min(maxWidth, availableWidth).toDouble()),
          child: SizedBox(width: double.infinity, child: child),
        ),
      );
    },
  );
}

/// Centers content at a readable width and lets it fill a narrow screen.
/// Use it instead of repeating Align + ConstrainedBox on every page.
class ReadableWidth extends StatelessWidget {
  const ReadableWidth({required this.child, this.maxWidth = 820, super.key});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: SizedBox(width: double.infinity, child: child),
    ),
  );
}

/// Centers content and adds responsive side gutters for pages that own their
/// own scaffold. Use inside a scroll view or a bounded page body.
class ResponsiveContent extends StatelessWidget {
  const ResponsiveContent({required this.child, this.maxWidth = 1200, this.padding, super.key});

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final gutter = context.pageGutter();
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: padding ?? EdgeInsets.symmetric(horizontal: gutter),
          child: child,
        ),
      ),
    );
  }
}

/// A grid that calculates columns from its local constraints (not the screen),
/// which keeps cards usable in split panes, dialogs, rails and resized windows.
class ResponsiveGrid extends StatelessWidget {
  const ResponsiveGrid({
    required this.children,
    this.minTileWidth = 260,
    this.maxColumns = 4,
    this.mainAxisSpacing = AppSpace.md,
    this.crossAxisSpacing = AppSpace.md,
    this.childAspectRatio = 1.4,
    this.padding,
    super.key,
  });

  final List<Widget> children;
  final double minTileWidth;
  final int maxColumns;
  final double mainAxisSpacing;
  final double crossAxisSpacing;
  final double childAspectRatio;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth.isFinite ? constraints.maxWidth : MediaQuery.sizeOf(context).width;
      final columns = (width / minTileWidth).floor().clamp(1, maxColumns).toInt();
      return GridView.count(
        padding: padding,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: columns,
        mainAxisSpacing: mainAxisSpacing,
        crossAxisSpacing: crossAxisSpacing,
        childAspectRatio: childAspectRatio,
        children: children,
      );
    },
  );
}
