import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/feedback/touch_feedback.dart';
import 'package:saleeb_app/core/theme/app_design.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';

/// Horizontally scrollable filter pills with accessible selection semantics.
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
    final textScale = MediaQuery.textScalerOf(context)
        .scale(1)
        .clamp(1.0, 2.0)
        .toDouble();
    return SizedBox(
      height: 48 * textScale,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: padding,
        itemCount: labels.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final active = i == selected;
          return Semantics(
            button: true,
            selected: active,
            label: labels[i],
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                enableFeedback: false,
                borderRadius: BorderRadius.circular(AppRadii.pill),
                onTap: () {
                  TouchFeedback.selection();
                  onChanged(i);
                },
                child: AnimatedContainer(
                  duration: AppMotion.accessible(context, AppMotion.standard),
                  constraints: BoxConstraints(minHeight: 48 * textScale),
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: active
                        ? AppColors.wineGradient
                        : AppColors.goldGradient,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                    border: Border.all(
                      color: active
                          ? AppColors.gold
                          : AppColors.gold.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Text(
                    labels[i],
                    style: AppText.chip.copyWith(
                      color: active
                          ? AppColors.onWineGradient
                          : AppColors.onGoldGradient,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
