import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/feedback/touch_feedback.dart';

/// Rounded, softly elevated surface with a tactile hover/press response.
class SaleebCard extends StatefulWidget {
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
  State<SaleebCard> createState() => _SaleebCardState();
}

class _SaleebCardState extends State<SaleebCard> {
  bool _hovered = false;
  bool _pressed = false;

  void _setHovered(bool value) {
    if (widget.onTap == null || _hovered == value) return;
    setState(() => _hovered = value);
  }

  void _setPressed(bool value) {
    if (widget.onTap == null || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(widget.radius);
    final interactive = widget.onTap != null;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final scale = reduceMotion || !interactive
        ? 1.0
        : (_pressed ? 0.985 : (_hovered ? 1.008 : 1.0));

    return Padding(
      padding: widget.margin,
      child: AnimatedScale(
        scale: scale,
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            borderRadius: shape,
            boxShadow: [
              BoxShadow(
                color: AppColors.wine.withValues(
                  alpha: _hovered ? 0.16 : 0.09,
                ),
                blurRadius: _hovered ? 20 : 14,
                offset: Offset(0, _hovered ? 8 : 5),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: Ink(
              decoration: BoxDecoration(
                gradient: widget.gradient ?? AppColors.cardGradient,
                borderRadius: shape,
                border: Border.all(
                  color: widget.borderColor ??
                      AppColors.gold.withValues(alpha: _hovered ? 0.58 : 0.3),
                ),
              ),
              child: InkWell(
                enableFeedback: false,
                borderRadius: shape,
                onTap: widget.onTap == null
                    ? null
                    : () {
                        TouchFeedback.tap();
                        widget.onTap!();
                      },
                onHover: _setHovered,
                onHighlightChanged: _setPressed,
                child: Padding(
                  padding: widget.padding,
                  child: widget.child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
