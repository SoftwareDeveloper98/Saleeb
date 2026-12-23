import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_assets.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/feedback/touch_feedback.dart';
import 'package:saleeb_app/core/constants/app_strings.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/animations.dart';
import 'package:saleeb_app/core/widgets/app_background.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';
import 'package:saleeb_app/core/widgets/gold_pill.dart';

/// The curved wine top bar with the logo, title pill and optional subtitle that
/// every inner screen of the references starts with.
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
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: top + 96,
          child: Stack(
            children: [
              Positioned.fill(
                child: ClipPath(
                  clipper: const _CurveClipper(),
                  child: DecoratedBox(
                    decoration: BoxDecoration(gradient: AppColors.wineGradient),
                  ),
                ),
              ),
              Positioned(
                top: top + 10,
                left: 0,
                right: 0,
                child: Column(
                  children: [
                    PopIn(
                      duration: 520,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(11),
                        child: const AppImage(
                          AppAssets.icon,
                          width: 44,
                          height: 44,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppStrings.appName,
                      style: AppText.h3.copyWith(color: AppColors.purple),
                    ),
                  ],
                ),
              ),
              if (onBack != null)
                PositionedDirectional(
                  start: 16,
                  top: top + 10,
                  child: _RoundIconButton(
                    icon: Icons.arrow_back_rounded,
                    onTap: onBack!,
                  ),
                ),
              if (trailing != null)
                PositionedDirectional(end: 16, top: top + 10, child: trailing!),
            ],
          ),
        ),
        const SizedBox(height: 4),
        GoldPill(title),
        if (subtitle != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.3)),
            ),
            child: Text(subtitle!, style: AppText.bodyMuted),
          ),
        ],
        const SizedBox(height: 10),
      ],
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.ivory,
      shape: const CircleBorder(),
      elevation: 2,
      child: InkWell(
        enableFeedback: false,
        customBorder: const CircleBorder(),
        onTap: () {
          TouchFeedback.tap();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: DirectionalIcon(icon, color: AppColors.wine, size: 22),
        ),
      ),
    );
  }
}

class _CurveClipper extends CustomClipper<Path> {
  const _CurveClipper();

  @override
  Path getClip(Size size) {
    return Path()
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.62)
      ..quadraticBezierTo(
        size.width / 2,
        -size.height * 0.1,
        0,
        size.height * 0.62,
      )
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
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
