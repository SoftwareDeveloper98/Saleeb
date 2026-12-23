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
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          gradient: AppColors.cardGradient,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: AppColors.gold.withValues(alpha: 0.4)),
          boxShadow: [
            BoxShadow(
              color: AppColors.wine.withValues(alpha: 0.18),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(1);
            final showLabels = items.isNotEmpty && constraints.maxWidth / items.length >= 64 && textScale <= 1.3;
            return Row(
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
            );
          },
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
    final color = selected ? AppColors.onWineGradient : AppColors.wine;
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
            borderRadius: BorderRadius.circular(AppRadii.control),
            onTap: () {
              TouchFeedback.selection();
              onTap();
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: AnimatedContainer(
                duration: AppMotion.accessible(context, AppMotion.standard),
                curve: Curves.easeOut,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  gradient: selected ? AppColors.wineGradient : null,
                  borderRadius: BorderRadius.circular(24),
                  border: selected ? Border.all(color: AppColors.gold, width: 1.2) : null,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        AnimatedScale(
                          scale: selected ? 1.12 : 1,
                          duration: AppMotion.accessible(context, AppMotion.standard),
                          child: Icon(data.icon, color: color, size: 26),
                        ),
                        if (data.badge > 0)
                          PositionedDirectional(
                            end: -6,
                            top: -4,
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
                      const SizedBox(height: 2),
                      Text(
                        data.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption.copyWith(
                          color: selected ? AppColors.onWineGradient : AppColors.textDark,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
