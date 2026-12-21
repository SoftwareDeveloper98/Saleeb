import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/utils/password_strength.dart';

/// Four-segment meter with a localized label under new-password fields.
class PasswordStrengthIndicator extends StatelessWidget {
  const PasswordStrengthIndicator({required this.password, super.key});

  final String password;

  @override
  Widget build(BuildContext context) {
    final strength = PasswordStrengthMeter.evaluate(password);
    final label = context.t(_labelKey(strength));
    final color = switch (strength) {
      PasswordStrength.weak => AppColors.danger,
      PasswordStrength.fair => AppColors.warning,
      PasswordStrength.good => AppColors.info,
      PasswordStrength.strong => AppColors.success,
    };
    final active = strength.index + 1;
    return Semantics(
      container: true,
      label: context.t('auth.passwordStrength.label', {'level': label}),
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsetsDirectional.only(top: 6, start: 6, end: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  for (var i = 0; i < PasswordStrength.values.length; i++) ...[
                    if (i > 0) const SizedBox(width: 4),
                    Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        height: 4,
                        decoration: BoxDecoration(
                          color: i < active ? color : AppColors.lavender,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              Text(label, style: AppText.caption.copyWith(color: color, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }

  static String _labelKey(PasswordStrength strength) => switch (strength) {
    PasswordStrength.weak => 'auth.passwordStrength.weak',
    PasswordStrength.fair => 'auth.passwordStrength.fair',
    PasswordStrength.good => 'auth.passwordStrength.good',
    PasswordStrength.strong => 'auth.passwordStrength.strong',
  };
}
