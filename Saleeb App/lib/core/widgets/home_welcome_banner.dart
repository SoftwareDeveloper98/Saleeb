import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/theme/saleeb_palette.dart';
import 'package:saleeb_app/core/feedback/touch_feedback.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_design.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';

/// A personal, high-contrast welcome surface reused by student and staff home.
/// Its action row wraps naturally on narrow phones and at large text scales.
class HomeWelcomeBanner extends StatelessWidget {
  const HomeWelcomeBanner({
    required this.avatar,
    required this.greeting,
    required this.message,
    this.actions = const [],
    super.key,
  });

  final Widget avatar;
  final String greeting;
  final String message;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      margin: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.lg,
        0,
        AppSpace.lg,
        AppSpace.lg,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [palette.primaryLight, palette.primaryDark],
        ),
        borderRadius: BorderRadius.circular(AppRadii.hero),
        boxShadow: [
          BoxShadow(
            color: AppColors.wine.withValues(alpha: 0.18),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadii.hero),
        child: Stack(
          children: [
            PositionedDirectional(
              end: -40,
              top: -52,
              child: IgnorePointer(
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.white.withValues(alpha: 0.08),
                      width: 22,
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpace.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      avatar,
                      const SizedBox(width: AppSpace.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              greeting,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.h2.copyWith(
                                color: AppColors.onWineGradient,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: AppSpace.xs),
                            Text(
                              message,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.caption.copyWith(
                                color: AppColors.onWineGradient,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (actions.isNotEmpty) ...[
                    const SizedBox(height: AppSpace.md),
                    Wrap(
                      spacing: AppSpace.sm,
                      runSpacing: AppSpace.sm,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: actions,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Circular action treatment for notifications and role-specific home actions.
class HomeWelcomeIconAction extends StatelessWidget {
  const HomeWelcomeIconAction({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.badge = 0,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final badgeText = badge > 0
        ? context.l10n.number(badge > 99 ? 99 : badge)
        : null;
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Semantics(
        container: true,
        label: label,
        value: badgeText,
        button: true,
        child: Material(
          color: AppColors.onWineGradient.withValues(alpha: 0.14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.control),
            side: BorderSide(color: AppColors.onWineGradient.withValues(alpha: 0.5)),
          ),
          child: InkWell(
            enableFeedback: false,
            customBorder: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.control),
            ),
            onTap: () {
              TouchFeedback.selection();
              onPressed();
            },
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: Badge(
                  isLabelVisible: badge > 0,
                  label: ExcludeSemantics(child: Text(badgeText ?? '')),
                  backgroundColor: AppColors.danger,
                  child: Icon(icon, size: 22, color: AppColors.onWineGradient),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
