import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/feedback/touch_feedback.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';

/// Horizontally scrollable filter pills (selected = wine, others = gold-cream).
class PillTabs extends StatelessWidget {
  const PillTabs({
    required this.labels,
    required this.selected,
    required this.onChanged,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
    super.key,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: padding,
        itemCount: labels.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final active = i == selected;
          return GestureDetector(
            onTap: () {
              TouchFeedback.selection();
              onChanged(i);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 22),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: active
                    ? AppColors.wineGradient
                    : AppColors.goldGradient,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: active
                      ? AppColors.gold
                      : AppColors.gold.withValues(alpha: 0.5),
                ),
              ),
              child: Text(
                labels[i],
                style: AppText.chip.copyWith(
                  color: active ? AppColors.white : AppColors.textDark,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
