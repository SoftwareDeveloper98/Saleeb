import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_assets.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/constants/app_strings.dart';
import 'package:saleeb_app/core/feedback/touch_feedback.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_design.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_background.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';

/// Compact branded page header shared by feature screens and home surfaces.
/// It keeps the app identity while giving each page a clear, readable title.
class SaleebHeader extends StatelessWidget {
  const SaleebHeader({
    required this.title,
    this.subtitle,
    this.onBack,
    this.trailing,
    super.key,
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final hasBack = onBack != null;
    return Container(
      // Keep the branded header visually distinct from the first page card.
      // Without this breathing room, adjacent rounded surfaces can read as one
      // overlapping block on compact phones.
      margin: const EdgeInsets.only(bottom: AppSpace.md),
      padding: EdgeInsetsDirectional.fromSTEB(
        AppSpace.lg,
        top + AppSpace.sm,
        AppSpace.lg,
        AppSpace.lg,
      ),
      decoration: BoxDecoration(
        gradient: AppColors.wineGradient,
        borderRadius: const BorderRadiusDirectional.only(
          bottomStart: Radius.circular(AppRadii.hero),
          bottomEnd: Radius.circular(AppRadii.hero),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.wine.withValues(alpha: 0.16),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (hasBack)
            _RoundIconButton(onTap: onBack!)
          else
            _BrandMark(),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!hasBack) ...[
                  Text(
                    AppStrings.appName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(
                      color: AppColors.onWineGradient,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpace.xs),
                ],
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.h2.copyWith(
                    color: AppColors.onWineGradient,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                  const SizedBox(height: AppSpace.xs),
                  Text(
                    subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(
                      color: AppColors.onWineGradient,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AppSpace.sm),
            IconTheme(
              data: IconThemeData(color: AppColors.onWineGradient),
              child: trailing!,
            ),
          ],
        ],
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    padding: const EdgeInsets.all(AppSpace.xs),
    decoration: BoxDecoration(
      color: AppColors.white.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(AppRadii.control),
      border: Border.all(color: AppColors.white.withValues(alpha: 0.28)),
    ),
    child: const AppImage(
      AppAssets.icon,
      width: 36,
      height: 36,
      fit: BoxFit.contain,
    ),
  );
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: context.t('common.back'),
    child: Material(
      color: AppColors.white.withValues(alpha: 0.16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.control),
        side: BorderSide(color: AppColors.white.withValues(alpha: 0.28)),
      ),
      child: InkWell(
        enableFeedback: false,
        customBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
        ),
        onTap: () {
          TouchFeedback.tap();
          onTap();
        },
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: DirectionalIcon(
              Icons.arrow_back_rounded,
              color: AppColors.onWineGradient,
              size: 22,
            ),
          ),
        ),
      ),
    ),
  );
}

/// A full inner screen: gradient background, [SaleebHeader] and a body.
class SaleebPage extends StatelessWidget {
  const SaleebPage({
    required this.title,
    required this.child,
    this.subtitle,
    this.onBack,
    this.trailing,
    this.floating,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final VoidCallback? onBack;
  final Widget? trailing;
  final Widget? floating;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: AppBackground(
        child: Column(
          children: [
            SaleebHeader(
              title: title,
              subtitle: subtitle,
              onBack: onBack,
              trailing: trailing,
            ),
            Expanded(child: child),
            ?floating,
          ],
        ),
      ),
    );
  }
}
