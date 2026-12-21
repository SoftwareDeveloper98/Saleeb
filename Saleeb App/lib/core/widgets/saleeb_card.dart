import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';

/// Rounded, softly shadowed cream card (the basic surface of the design).
class SaleebCard extends StatelessWidget {
  const SaleebCard({
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.margin = EdgeInsets.zero,
    this.onTap,
    this.radius = 22,
    this.gradient,
    this.borderColor,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final VoidCallback? onTap;
  final double radius;
  final Gradient? gradient;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    return Padding(
      padding: margin,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: shape,
          boxShadow: [
            BoxShadow(
              color: AppColors.wine.withValues(alpha: 0.10),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: Ink(
            decoration: BoxDecoration(
              gradient: gradient ?? AppColors.cardGradient,
              borderRadius: shape,
              border: Border.all(
                color: borderColor ?? AppColors.gold.withValues(alpha: 0.35),
              ),
            ),
            child: InkWell(
              borderRadius: shape,
              onTap: onTap,
              child: Padding(padding: padding, child: child),
            ),
          ),
        ),
      ),
    );
  }
}
