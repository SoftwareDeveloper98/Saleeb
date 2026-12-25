import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/feedback/touch_feedback.dart';
import 'package:saleeb_app/core/theme/app_design.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/utils/arabic.dart';

class NavItemData {
  const NavItemData({required this.icon, required this.label, this.badge = 0});

  final IconData icon;
  final String label;
  final int badge;
}

/// The floating rounded bottom navigation from the references.
/// Items are laid out in reading order (first item at the right in RTL).
class SaleebBottomNav extends StatelessWidget {
  const SaleebBottomNav({
    required this.items,
    required this.currentIndex,
    required this.onTap,
    super.key,
  });

  final List<NavItemData> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border(top: BorderSide(color: AppColors.lavender.withValues(alpha: 0.9))),
        boxShadow: [
          BoxShadow(
            color: AppColors.textDark.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: LayoutBuilder(
            builder: (context, box) {
              final n = items.length;
              final slot = n == 0 ? box.maxWidth : box.maxWidth / n;
              final pillWidth = (slot * 0.72).clamp(28.0, 76.0);
              final pillLeft = currentIndex.clamp(0, n <= 0 ? 0 : n - 1) * slot +
                  (slot - pillWidth) / 2;
              final reduce = MediaQuery.disableAnimationsOf(context);
              // Hide labels before they crowd, so each tab keeps its icon and
              // its screen-reader name on narrow phones and large text.
              final scale = MediaQuery.textScalerOf(context).scale(1);
              final longest = items.fold<int>(
                0,
                (m, e) => e.label.length > m ? e.label.length : m,
              );
              final showLabels = n > 0 && slot >= longest * 6.6 * scale + 8;
              return Stack(
                children: [
                  if (n > 0)
                    AnimatedPositionedDirectional(
                      duration: reduce
                          ? Duration.zero
                          : AppMotion.accessible(context, AppMotion.standard),
                      curve: Curves.easeOutBack,
                      start: pillLeft,
                      top: 7,
                      width: pillWidth,
                      height: 30,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.wine.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                      ),
                    ),
                  Positioned.fill(
                    child: Row(
                      children: [
                        for (var i = 0; i < items.length; i++)
                          Expanded(
                            child: _NavButton(
                              data: items[i],
                              selected: i == currentIndex,
                              showLabel: showLabels,
                              onTap: () => onTap(i),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.data,
    required this.selected,
    required this.showLabel,
    required this.onTap,
  });

  final NavItemData data;
  final bool selected;
  final bool showLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.wine : AppColors.textMuted;
    return Tooltip(
      message: data.label,
      excludeFromSemantics: true,
      child: Semantics(
        label: data.label,
        button: true,
        selected: selected,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            enableFeedback: false,
            onTap: () {
              TouchFeedback.selection();
              onTap();
            },
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AnimatedScale(
                      scale: selected ? 1.1 : 1,
                      duration: AppMotion.accessible(context, AppMotion.quick),
                      child: Icon(data.icon, color: color, size: 25),
                    ),
                    if (data.badge > 0)
                      PositionedDirectional(
                        end: -8,
                        top: -5,
                        child: Container(
                          constraints: const BoxConstraints(minWidth: 16),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            color: AppColors.danger,
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(color: AppColors.white, width: 1),
                          ),
                          child: Text(
                            data.badge > 9 ? '+${ar(9)}' : ar(data.badge),
                            textAlign: TextAlign.center,
                            style: AppText.caption.copyWith(color: AppColors.white, fontSize: 9, height: 1.4),
                          ),
                        ),
                      ),
                  ],
                ),
                if (showLabel) ...[
                  const SizedBox(height: 3),
                  ExcludeSemantics(
                    child: Text(
                      data.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: AppText.caption.copyWith(
                        color: color,
                        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                        fontSize: 11,
                        height: 1.1,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
