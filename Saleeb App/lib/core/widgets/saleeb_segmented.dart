import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/feedback/touch_feedback.dart';
import 'package:saleeb_app/core/theme/app_design.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/theme/saleeb_palette.dart';

/// One option of a [SaleebSegmented] control.
class SaleebSegment<T> {
  const SaleebSegment({
    required this.value,
    required this.label,
    this.icon,
    this.enabled = true,
  });

  final T value;
  final String label;
  final IconData? icon;
  final bool enabled;
}

/// Pill-style segmented selector that wraps onto extra lines instead of
/// overflowing, so it stays usable on narrow phones, desktop and large text.
///
/// Selection is announced to screen readers, follows the active season palette
/// and skips its animation when reduced motion is requested.
class SaleebSegmented<T> extends StatelessWidget {
  const SaleebSegmented({
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.spacing = 8,
    this.runSpacing = 8,
    this.expanded = false,
    this.enabled = true,
    super.key,
  });

  final List<SaleebSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;
  final double spacing;
  final double runSpacing;

  /// When true the pills share the available width equally on one line.
  final bool expanded;

  /// Disables the whole control; individual options can also set
  /// [SaleebSegment.enabled] to `false`.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final pills = [
      for (final segment in segments)
        _SegmentPill<T>(
          segment: segment,
          active: segment.value == selected,
          reduceMotion: reduceMotion,
          enabled: enabled && segment.enabled,
          onTap: () {
            if (!enabled || !segment.enabled || segment.value == selected) {
              return;
            }
            TouchFeedback.selection();
            onChanged(segment.value);
          },
        ),
    ];
    if (expanded) {
      return Row(
        children: [
          for (var i = 0; i < pills.length; i++) ...[
            if (i > 0) SizedBox(width: spacing),
            Expanded(child: pills[i]),
          ],
        ],
      );
    }
    return Wrap(spacing: spacing, runSpacing: runSpacing, children: pills);
  }
}

class _SegmentPill<T> extends StatelessWidget {
  const _SegmentPill({
    required this.segment,
    required this.active,
    required this.reduceMotion,
    required this.enabled,
    required this.onTap,
  });

  final SaleebSegment<T> segment;
  final bool active;
  final bool reduceMotion;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final foreground = active ? AppColors.onWine : palette.textDark;
    final inActiveFill = palette.primary.withValues(
      alpha: palette.isDark ? 0.18 : 0.07,
    );
    return Semantics(
      button: true,
      enabled: enabled,
      selected: active,
      label: segment.label,
      child: Opacity(
        opacity: enabled ? 1 : 0.45,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            onTap: enabled ? onTap : null,
            child: AnimatedContainer(
              duration: reduceMotion ? Duration.zero : AppMotion.standard,
              curve: Curves.easeOutCubic,
              constraints: const BoxConstraints(
                minHeight: 44,
                minWidth: AppSpace.touchTarget,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: active ? palette.primary : inActiveFill,
                borderRadius: BorderRadius.circular(AppRadii.pill),
                border: Border.all(
                  color: active
                      ? palette.primary
                      : palette.primary.withValues(
                          alpha: palette.isDark ? 0.38 : 0.18,
                        ),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (segment.icon != null) ...[
                    Icon(segment.icon, size: 18, color: foreground),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      segment.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: AppText.chip.copyWith(
                        color: foreground,
                        fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
