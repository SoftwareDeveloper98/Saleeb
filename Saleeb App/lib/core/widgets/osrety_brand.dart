import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/constants/app_assets.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';

/// Shared bilingual Osrety wordmark. Keep technical package/bundle identifiers
/// unchanged; this is the user-facing identity shown throughout the app.
class OsretyBrand extends StatelessWidget {
  const OsretyBrand({
    super.key,
    this.scale = 1,
    this.showIcon = false,
    this.showDescription = false,
    this.inverse = false,
    this.center = true,
  });

  final double scale;
  final bool showIcon;
  final bool showDescription;
  final bool inverse;
  final bool center;

  static const navy = AppColors.brandNavy;
  static const ochre = AppColors.brandOchre;
  static const white = AppColors.brandCream;

  @override
  Widget build(BuildContext context) {
    final ink = inverse ? white : navy;
    final accent = inverse ? AppColors.brandAccent : ochre;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: center ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        if (showIcon) ...[
          AppImage(AppAssets.icon, width: 92 * scale, height: 92 * scale, fit: BoxFit.contain),
          SizedBox(height: 8 * scale),
        ],
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                'Osrety',
                maxLines: 1,
                style: TextStyle(
                  color: ink,
                  fontFamily: 'serif',
                  fontSize: 54 * scale,
                  fontWeight: FontWeight.w400,
                  letterSpacing: -2.2 * scale,
                  height: 1,
                ),
              ),
              SizedBox(width: 18 * scale),
              Text(
                'أسرتي',
                textDirection: TextDirection.rtl,
                maxLines: 1,
                style: AppText.display.copyWith(
                  color: accent,
                  fontSize: 36 * scale,
                  fontWeight: FontWeight.w600,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 3 * scale),
        Text(
          '“My family”',
          textAlign: center ? TextAlign.center : TextAlign.start,
          style: TextStyle(
            color: accent,
            fontFamily: 'serif',
            fontSize: 23 * scale,
            fontStyle: FontStyle.italic,
            height: 1.25,
          ),
        ),
        if (showDescription) ...[
          SizedBox(height: 12 * scale),
          Text(
            context.t('app.description'),
            textAlign: center ? TextAlign.center : TextAlign.start,
            style: AppText.body.copyWith(
              color: ink,
              fontSize: 15 * scale,
              height: 1.5,
            ),
          ),
        ],
      ],
    );
  }
}
