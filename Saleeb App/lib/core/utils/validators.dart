import 'package:saleeb_app/core/config/app_config.dart';

/// Why a candidate password is rejected by the server policy.
enum PasswordIssue { tooShort, missingLetter, missingDigit }

abstract final class Validators {
  static final _digitsOnly = RegExp(r'^\d+$');
  static final _letter = RegExp(r'\p{L}', unicode: true);
  static final _digit = RegExp(r'\p{Nd}', unicode: true);

  /// Egyptian mobile numbers: 11 digits, starting with 010/011/012/015.
  static bool isValidEgyptianMobile(String value) {
    final cleaned = normalizePhone(value);
    return RegExp(r'^01[0125]\d{8}$').hasMatch(cleaned);
  }

  /// Removes phone-number separators and converts Arabic numerals to ASCII.
  static String normalizePhone(String value) {
    final buffer = StringBuffer();
    for (final unit in value.runes) {
      final ch = String.fromCharCode(unit);
      if (unit >= 0x0660 && unit <= 0x0669) {
        buffer.write(unit - 0x0660);
      } else if (unit >= 0x06F0 && unit <= 0x06F9) {
        buffer.write(unit - 0x06F0);
      } else if (RegExp(r'[\s\-()+]').hasMatch(ch)) {
        continue;
      } else {
        buffer.write(ch);
      }
    }
    return buffer.toString();
  }

  static bool isDigits(String value) => _digitsOnly.hasMatch(value);

  /// Converts Arabic-Indic and Eastern Arabic-Indic numerals to ASCII digits.
  static String normalizeDigits(String value) => String.fromCharCodes(value.runes.map((unit) {
    if (unit >= 0x0660 && unit <= 0x0669) return unit - 0x0660 + 0x30;
    if (unit >= 0x06F0 && unit <= 0x06F9) return unit - 0x06F0 + 0x30;
    return unit;
  }));

  static bool isValidNationalId(String value) =>
      RegExp(r'^\d{14}$').hasMatch(normalizeDigits(value).trim());

  static bool isValidFullName(String value) {
    final parts = value.trim().split(RegExp(r'\s+'));
    return parts.length >= 2 && parts.every((p) => p.length >= 2);
  }

  static bool isValidFourPartName(String value) {
    final parts = value.trim().split(RegExp(r'\s+'));
    return parts.length == 4 && parts.every((p) => p.length >= 2);
  }

  /// Mirrors the server's `PasswordService.Validate`: at least
  /// [AppConfig.minPasswordLength] characters including a letter and a digit
  /// (Unicode letters/digits, so Arabic passwords follow the same rule).
  static PasswordIssue? passwordIssue(String value) {
    if (value.length < AppConfig.minPasswordLength) {
      return PasswordIssue.tooShort;
    }
    if (!_letter.hasMatch(value)) return PasswordIssue.missingLetter;
    if (!_digit.hasMatch(value)) return PasswordIssue.missingDigit;
    return null;
  }

  static bool isValidPassword(String value) => passwordIssue(value) == null;
}
