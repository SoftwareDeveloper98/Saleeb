import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/feedback/touch_feedback.dart';
import 'package:saleeb_app/core/theme/app_design.dart';
import 'package:saleeb_app/core/theme/app_look.dart';
import 'package:saleeb_app/core/theme/saleeb_palette.dart';
import 'package:saleeb_app/features/seasons/domain/season_theme.dart';

/// Rounded, softly elevated surface with a tactile hover/press response.
///
/// The default radius, fill, border and shadow follow the card style of the
/// active season theme ([SaleebLook.cardStyle]); callers can still pass an
/// explicit [radius] or [gradient] for special cards. The accent border is
/// reserved for featured cards (`featured: true`), so ordinary cards stay
/// quiet and light.
class SaleebCard extends StatefulWidget {
  const SaleebCard({
    required this.child,
    this.padding = const EdgeInsets.all(AppSpace.lg),
    this.margin = EdgeInsets.zero,
    this.onTap,
    this.radius,
    this.gradient,
    this.borderColor,
    this.featured = false,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final VoidCallback? onTap;
  final double? radius;
  final Gradient? gradient;
  final Color? borderColor;

  /// Featured cards get the seasonal accent border and a soft accent glow.
  final bool featured;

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
    final look = SaleebLook.of(context);
    final palette = context.palette;
    final shape = BorderRadius.circular(widget.radius ?? look.cardRadius);
    final interactive = widget.onTap != null;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final scale = reduceMotion || !interactive
        ? 1.0
        : (_pressed ? 0.985 : (_hovered ? 1.008 : 1.0));

    final isGlass = look.cardStyle == ThemeShape.glass;
    final isPaper = look.cardStyle == ThemeShape.paper;
    final baseShadow = look.cardShadow.isNotEmpty ? look.cardShadow.first : null;
    final shadowColor = look.isDark
        ? AppColors.black.withValues(alpha: _hovered ? 0.45 : 0.35)
        : palette.primary.withValues(alpha: _hovered ? 0.14 : 0.07);
    final featuredShadow = BoxShadow(
      color: palette.accent.withValues(alpha: look.isDark ? 0.26 : 0.18),
      blurRadius: _hovered ? 24 : 20,
      offset: Offset(0, _hovered ? 9 : 7),
    );
    final shadow = widget.featured && widget.borderColor == null
        ? featuredShadow
        : _hovered
        ? BoxShadow(
            color: isGlass || isPaper ? (baseShadow?.color ?? shadowColor) : shadowColor,
            blurRadius: isPaper ? 7 : 20,
            offset: Offset(0, isPaper ? 3 : 7),
          )
        : (baseShadow ?? BoxShadow(color: shadowColor, blurRadius: 12, offset: const Offset(0, 4)));
    final effectiveBorder = widget.borderColor ??
        (widget.featured
            ? (look.isDark
                ? palette.accent.withValues(alpha: 0.75)
                : palette.accent)
            : _hovered
                ? palette.primary.withValues(alpha: look.isDark ? 0.45 : 0.26)
                : look.cardBorder);

    final Gradient? fill = widget.gradient ??
        (isPaper
            ? null
            : isGlass
            ? LinearGradient(
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
                colors: look.isDark
                    ? [AppColors.white.withValues(alpha: 0.12), AppColors.white.withValues(alpha: 0.05)]
                    : [AppColors.white.withValues(alpha: 0.66), AppColors.white.withValues(alpha: 0.38)],
              )
            : AppColors.cardGradient);

    return Padding(
      padding: widget.margin,
      child: AnimatedScale(
        scale: scale,
        duration: AppMotion.accessible(context, AppMotion.quick),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: AppMotion.accessible(context, AppMotion.standard),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            borderRadius: shape,
            boxShadow: [shadow],
          ),
          child: Material(
            color: Colors.transparent,
            child: Ink(
              decoration: BoxDecoration(
                color: fill == null ? AppColors.card : null,
                gradient: fill,
                borderRadius: shape,
                border: Border.all(color: effectiveBorder),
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
