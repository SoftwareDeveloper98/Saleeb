import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/constants/app_strings.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/animated_counter.dart';

/// A gold coin icon. Stavro is the app's points currency.
class StafroCoin extends StatelessWidget {
  const StafroCoin({this.size = 26, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFE9A0), AppColors.gold],
        ),
        border: Border.all(color: const Color(0xFFD29A2E), width: 1.5),
      ),
      child: Icon(
        Icons.star_rounded,
        size: size * 0.62,
        color: AppColors.white,
      ),
    );
  }
}

/// Pill showing a Stavro amount, with an animated counter.
class StafroChip extends StatelessWidget {
  const StafroChip({
    required this.amount,
    this.onTap,
    this.large = false,
    super.key,
  });

  final int amount;
  final VoidCallback? onTap;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final style = (large ? AppText.h2 : AppText.chip).copyWith(
      color: AppColors.onGoldGradient,
      fontWeight: FontWeight.w800,
    );
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Ink(
          padding: EdgeInsets.symmetric(
            horizontal: large ? 16 : 12,
            vertical: large ? 8 : 5,
          ),
          decoration: BoxDecoration(
            gradient: AppColors.goldGradient,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.gold.withValues(alpha: 0.8)),
          ),
          // Scales down instead of overflowing in a narrow slot (small cards, big fonts).
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                StafroCoin(size: large ? 30 : 24),
                const SizedBox(width: 8),
                AnimatedCounter(
                  value: amount,
                  style: style,
                  suffix: ' ${AppStrings.stafro}',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
