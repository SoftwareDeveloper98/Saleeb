import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/config/app_config.dart';
import 'package:saleeb_app/core/utils/password_strength.dart';
import 'package:saleeb_app/core/utils/validators.dart';

void main() {
  group('password policy (mirrors backend PasswordService.Validate)', () {
    test('client minimum matches the backend rule', () {
      expect(AppConfig.minPasswordLength, 8);
    });

    test('reports the exact reason a password is rejected', () {
      expect(Validators.passwordIssue(''), PasswordIssue.tooShort);
      expect(Validators.passwordIssue('Abcdef1'), PasswordIssue.tooShort);
      expect(Validators.passwordIssue('abcdefgh'), PasswordIssue.missingDigit);
      expect(Validators.passwordIssue('12345678'), PasswordIssue.missingLetter);
      expect(Validators.passwordIssue('1234-678'), PasswordIssue.missingLetter);
      expect(Validators.passwordIssue('abcdefg1'), isNull);
      expect(Validators.passwordIssue('Abcdef1!'), isNull);
    });

    test('Unicode letters and digits count (Arabic passwords)', () {
      expect(Validators.passwordIssue('كلمةمرور1'), isNull);
      expect(Validators.passwordIssue('كلمةمرور١'), isNull);
      expect(Validators.passwordIssue('كلمةمرور'), PasswordIssue.missingDigit);
      expect(Validators.passwordIssue('١٢٣٤٥٦٧٨'), PasswordIssue.missingLetter);
    });

    test('isValidPassword accepts only policy-compliant values', () {
      expect(Validators.isValidPassword('123456'), isFalse);
      expect(Validators.isValidPassword('secret1'), isFalse);
      expect(Validators.isValidPassword('secret12'), isTrue);
      expect(Validators.isValidPassword('Abcdef1!'), isTrue);
    });
  });

  group('PasswordStrengthMeter', () {
    test('policy violations are always weak', () {
      expect(PasswordStrengthMeter.evaluate(''), PasswordStrength.weak);
      expect(PasswordStrengthMeter.evaluate('12345678'), PasswordStrength.weak);
      expect(PasswordStrengthMeter.evaluate('abcdefgh'), PasswordStrength.weak);
      expect(PasswordStrengthMeter.evaluate('Abc1'), PasswordStrength.weak);
    });

    test('valid passwords climb from fair to strong', () {
      expect(
        PasswordStrengthMeter.evaluate('abcdefg1'),
        PasswordStrength.fair,
      );
      expect(
        PasswordStrengthMeter.evaluate('Abcdefg1'),
        PasswordStrength.good,
      );
      expect(
        PasswordStrengthMeter.evaluate('abcdefghijk1'),
        PasswordStrength.good,
      );
      expect(
        PasswordStrengthMeter.evaluate('Abcdefg1!'),
        PasswordStrength.strong,
      );
      expect(
        PasswordStrengthMeter.evaluate('Abcdefghijklmn1'),
        PasswordStrength.strong,
      );
      expect(
        PasswordStrengthMeter.evaluate('abcdefghijklmn12'),
        PasswordStrength.strong,
      );
    });
  });
}
