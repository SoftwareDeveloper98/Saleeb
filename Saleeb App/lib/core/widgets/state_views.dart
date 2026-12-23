import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/constants/app_strings.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.title,
    this.message,
    this.icon = Icons.auto_awesome_outlined,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String title;
  final String? message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final boundedHeight = constraints.hasBoundedHeight;
        final compact = boundedHeight && constraints.maxHeight < 300;
        final tight = boundedHeight && constraints.maxHeight < 150;
        final halo = tight ? 40.0 : compact ? 56.0 : 88.0;
        final iconSize = tight ? 22.0 : compact ? 28.0 : 42.0;
        final padding = tight
            ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
            : compact
            ? const EdgeInsets.symmetric(horizontal: 16, vertical: 12)
            : const EdgeInsets.all(28);
        final content = Padding(
          padding: padding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: halo,
                height: halo,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppColors.goldGradient,
                  border: Border.all(color: AppColors.gold),
                ),
                child: Icon(icon, size: iconSize, color: AppColors.onGoldGradient),
              ),
              SizedBox(height: tight ? 6 : compact ? 8 : 16),
              Text(
                title,
                style: compact ? AppText.h3 : AppText.h2,
                textAlign: TextAlign.center,
              ),
              if (message != null) ...[
                SizedBox(height: compact ? 4 : 6),
                Text(
                  message!,
                  style: compact ? AppText.caption : AppText.bodyMuted,
                  textAlign: TextAlign.center,
                ),
              ],
              if (actionLabel != null && onAction != null) ...[
                SizedBox(height: compact ? 10 : 18),
                PrimaryButton(
                  label: actionLabel!,
                  onPressed: onAction,
                  dense: true,
                ),
              ],
            ],
          ),
        );

        if (!boundedHeight) return Center(child: content);

        // Bounded slots (fixed-height cards, short landscape panes, large text
        // scales) scroll instead of throwing a RenderFlex overflow.
        return SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(child: content),
          ),
        );
      },
    );
  }
}

class ErrorState extends StatelessWidget {
  const ErrorState({
    this.message,
    this.onRetry,
    super.key,
  });

  final String? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.cloud_off_outlined,
      title: AppStrings.somethingWentWrong,
      message: message ?? AppStrings.genericError,
      actionLabel: onRetry == null ? null : AppStrings.retry,
      onAction: onRetry,
    );
  }
}
