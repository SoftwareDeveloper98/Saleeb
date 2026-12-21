import 'package:saleeb_app/core/utils/validators.dart';

/// Coarse strength bands shown under password fields.
///
/// A password that fails the server policy is always [weak]; valid passwords
/// start at [fair] and move up with length and variety.
enum PasswordStrength { weak, fair, good, strong }

abstract final class PasswordStrengthMeter {
  static final _upper = RegExp(r'\p{Lu}', unicode: true);
  static final _lower = RegExp(r'\p{Ll}', unicode: true);
  static final _symbol = RegExp(r'[^\p{L}\p{Nd}\s]', unicode: true);

  static PasswordStrength evaluate(String password) {
    if (Validators.passwordIssue(password) != null) {
      return PasswordStrength.weak;
    }
    final hasMixedCase = _upper.hasMatch(password) && _lower.hasMatch(password);
    final hasSymbol = _symbol.hasMatch(password);
    final isLong = password.length >= 12;
    var score = 2;
    if (hasMixedCase || isLong) score++;
    if ((hasMixedCase && hasSymbol) || (isLong && (hasMixedCase || hasSymbol)) || password.length >= 16) {
      score++;
    }
    return switch (score) {
      2 => PasswordStrength.fair,
      3 => PasswordStrength.good,
      _ => PasswordStrength.strong,
    };
  }
}
