import 'package:flutter/material.dart';
import 'package:saleeb_app/core/theme/saleeb_palette.dart';

/// One pull-to-refresh style for every page: themed colours, thin stroke and
/// a soft elevation that works in light, dark and every season palette.
class SaleebRefresh extends StatelessWidget {
  const SaleebRefresh({
    required this.onRefresh,
    required this.child,
    this.edgeOffset = 0,
    this.displacement = 28,
    super.key,
  });

  final Future<void> Function() onRefresh;
  final Widget child;
  final double edgeOffset;
  final double displacement;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return RefreshIndicator(
      onRefresh: onRefresh,
      color: palette.primary,
      backgroundColor: palette.surface,
      strokeWidth: 2.6,
      elevation: 2,
      displacement: displacement,
      edgeOffset: edgeOffset,
      child: child,
    );
  }
}
