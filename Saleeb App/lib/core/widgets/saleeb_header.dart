import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/constants/app_assets.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/constants/app_strings.dart';
import 'package:saleeb_app/core/feedback/touch_feedback.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_design.dart';
import 'package:saleeb_app/core/theme/app_look.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/theme/saleeb_palette.dart';
import 'package:saleeb_app/core/widgets/app_background.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';
import 'package:saleeb_app/features/seasons/domain/season_theme.dart';

/// Compact branded page header shared by feature screens and home surfaces.
/// It keeps the app identity while giving each page a clear, readable title.
///
/// The background follows the season theme's header style
/// ([SaleebLook.headerStyle]): gradient, solid, image art or a light glass bar.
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
    final palette = context.palette;
    final look = SaleebLook.of(context);
    final style = look.headerStyle;
    final glass = style == ThemeShape.glass;
    final solid = style == ThemeShape.solid;
    final art = style == ThemeShape.image && (look.headerImage?.isNotEmpty ?? false);
    final fg = glass ? palette.textDark : (solid ? AppColors.onWine : AppColors.onWineGradient);
    final radius = BorderRadius.circular(look.heroRadius);
    final Decoration decoration = glass
        ? BoxDecoration(
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [
                Color.lerp(palette.surface, palette.primary, 0.14)!,
                Color.lerp(palette.surface, palette.primary, 0.04)!,
              ],
            ),
            borderRadius: radius,
            border: Border.all(color: palette.primary.withValues(alpha: 0.14)),
            boxShadow: [
              BoxShadow(
                color: palette.primary.withValues(alpha: 0.08),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          )
        : BoxDecoration(
            color: solid ? palette.primary : null,
            gradient: solid
                ? null
                : LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      palette.primaryLight,
                      palette.primary,
                      palette.primaryDark,
                    ],
                  ),
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: palette.primary.withValues(alpha: 0.16),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          );
    final row = Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.lg,
        AppSpace.sm,
        AppSpace.lg,
        AppSpace.lg,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (hasBack)
            _RoundIconButton(onTap: onBack!, color: fg)
          else
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _MenuButton(color: fg),
                const SizedBox(width: 10),
                _BrandMark(color: fg),
              ],
            ),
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
                      color: fg,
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
                    color: fg,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                  const SizedBox(height: AppSpace.xs),
                  Text(
                    subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(color: fg),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AppSpace.sm),
            IconTheme(
              data: IconThemeData(color: fg),
              child: trailing!,
            ),
          ],
        ],
      ),
    );
    final panel = Container(
      // Keep the branded header visually distinct from the first page card.
      // Without this breathing room, adjacent rounded surfaces can read as one
      // overlapping block on compact phones.
      // Float the header like a panel: side gaps keep it aligned with the
      // page cards instead of touching the screen edges.
      margin: EdgeInsetsDirectional.fromSTEB(
        AppSpace.lg,
        top,
        AppSpace.lg,
        AppSpace.md,
      ),
      clipBehavior: Clip.antiAlias,
      decoration: decoration,
      child: art
          ? Stack(
              children: [
                Positioned.fill(
                  child: ExcludeSemantics(
                    child: IgnorePointer(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          AppImage(look.headerImage!, fit: BoxFit.cover),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: AlignmentDirectional.topStart,
                                end: AlignmentDirectional.bottomEnd,
                                colors: [
                                  palette.primaryDark.withValues(alpha: 0.82),
                                  palette.primary.withValues(alpha: 0.58),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                row,
              ],
            )
          : row,
    );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1120),
        child: panel,
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    padding: const EdgeInsets.all(AppSpace.xs),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(AppRadii.control),
      border: Border.all(color: color.withValues(alpha: 0.28)),
    ),
    child: const AppImage(
      AppAssets.icon,
      width: 36,
      height: 36,
      fit: BoxFit.contain,
    ),
  );
}

/// Hamburger button that opens the full menu, like the Facebook top bar.
class _MenuButton extends StatelessWidget {
  const _MenuButton({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: context.t('common.more'),
    child: Material(
      color: color.withValues(alpha: 0.16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.control),
        side: BorderSide(color: color.withValues(alpha: 0.28)),
      ),
      child: InkWell(
        enableFeedback: false,
        customBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
        ),
        onTap: () {
          TouchFeedback.tap();
          context.push(AppRoutes.more);
        },
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: Icon(
              Icons.menu_rounded,
              color: color,
              size: 26,
            ),
          ),
        ),
      ),
    ),
  );
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.onTap, required this.color});

  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: context.t('common.back'),
    child: Material(
      color: color.withValues(alpha: 0.16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.control),
        side: BorderSide(color: color.withValues(alpha: 0.28)),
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
              color: color,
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
      backgroundColor: context.palette.background,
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
