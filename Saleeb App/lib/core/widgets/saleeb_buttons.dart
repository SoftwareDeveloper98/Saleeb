import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/feedback/touch_feedback.dart';
import 'package:saleeb_app/core/theme/app_design.dart';

/// Wine gradient button with a tactile press animation.
class PrimaryButton extends StatefulWidget {
  const PrimaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.gold = false,
    this.dense = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool gold;
  final bool dense;

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton> {
  bool _down = false;
  bool _hovered = false;
  bool _focused = false;

  bool get _enabled => widget.onPressed != null && !widget.loading;

  void _setHovered(bool value) {
    if (!_enabled || _hovered == value) return;
    setState(() => _hovered = value);
  }

  @override
  Widget build(BuildContext context) {
    final foreground = widget.gold
        ? AppColors.onGoldGradient
        : AppColors.onWineGradient;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnimatedScale(
      scale: !reduceMotion && _down && _enabled ? 0.975 : 1,
      duration: AppMotion.accessible(context, AppMotion.quick),
      curve: Curves.easeOutCubic,
      child: Opacity(
        opacity: widget.onPressed == null ? 0.5 : 1,
        child: MouseRegion(
          onEnter: (_) => _setHovered(true),
          onExit: (_) => _setHovered(false),
          child: Semantics(
            button: true,
            enabled: _enabled,
            label: widget.label,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                enableFeedback: false,
                customBorder: const StadiumBorder(),
                onFocusChange: (focused) {
                  if (_focused != focused) setState(() => _focused = focused);
                },
                onHighlightChanged: (pressed) {
                  if (_down != pressed) setState(() => _down = pressed);
                },
                onTap: _enabled
                    ? () {
                        TouchFeedback.tap();
                        widget.onPressed!();
                      }
                    : null,
                child: AnimatedContainer(
                  duration: AppMotion.accessible(context, AppMotion.standard),
                  curve: Curves.easeOutCubic,
                  constraints: BoxConstraints(
                    minHeight: widget.dense
                        ? AppSpace.touchTarget
                        : AppSpace.touchTarget + AppSpace.xs + 2,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.xl,
                    vertical: AppSpace.sm,
                  ),
                  decoration: BoxDecoration(
                    gradient: widget.gold
                        ? AppColors.goldGradient
                        : AppColors.wineGradient,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                    border: Border.all(
                      color: _focused ? foreground : AppColors.gold,
                      width: _focused ? 2.5 : 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (widget.gold ? AppColors.gold : AppColors.wine)
                            .withValues(alpha: _hovered ? 0.46 : 0.32),
                        blurRadius: _hovered ? 18 : 12,
                        offset: Offset(0, _hovered ? 7 : 5),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: widget.loading
                      ? reduceMotion
                          ? Icon(Icons.hourglass_top_rounded, color: foreground, size: 22)
                          : SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: foreground,
                              ),
                            )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (widget.icon != null) ...[
                              Icon(widget.icon, color: foreground, size: 22),
                              const SizedBox(width: AppSpace.sm),
                            ],
                            Flexible(
                              child: Text(
                                widget.label,
                                maxLines: 2,
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.button.copyWith(
                                  color: foreground,
                                  fontSize: widget.dense ? 14 : 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Outlined cream button for secondary actions.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.ivory,
      shape: StadiumBorder(
        side: BorderSide(
          color: AppColors.wine.withValues(alpha: 0.8),
          width: 1.5,
        ),
      ),
      child: Semantics(
        button: true,
        enabled: onPressed != null,
        label: label,
        child: InkWell(
          enableFeedback: false,
          customBorder: const StadiumBorder(),
          onTap: onPressed == null
              ? null
              : () {
                  TouchFeedback.tap();
                  onPressed!();
                },
          child: Container(
            constraints: const BoxConstraints(minHeight: AppSpace.touchTarget),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.xl,
              vertical: AppSpace.sm,
            ),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, color: AppColors.wine, size: 20),
                  const SizedBox(width: AppSpace.sm),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.h3.copyWith(color: AppColors.wine),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
