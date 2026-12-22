import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/utils/arabic.dart';
import 'package:saleeb_app/core/utils/validators.dart';

void main() {
  group('Validators', () {
    test('Egyptian mobile numbers', () {
      expect(Validators.isValidEgyptianMobile('01012345678'), isTrue);
      expect(Validators.isValidEgyptianMobile('٠١٠١٢٣٤٥٦٧٨'), isTrue);
      expect(Validators.isValidEgyptianMobile('0101234567'), isFalse);
      expect(Validators.isValidEgyptianMobile('02012345678'), isFalse);
    });

    test('full name needs at least two words', () {
      expect(Validators.isValidFullName('مينا ماجد'), isTrue);
      expect(Validators.isValidFullName('مينا'), isFalse);
    });

    test('registration requires a four-part name and a 14-digit national ID', () {
      expect(Validators.isValidFourPartName('مينا ماجد صبحي جرجس'), isTrue);
      expect(Validators.isValidFourPartName('مينا ماجد'), isFalse);
      expect(Validators.isValidFourPartName('مينا ماجد صبحي جرجس كامل'), isFalse);
      expect(Validators.isValidNationalId('30101010000001'), isTrue);
      expect(Validators.isValidNationalId('٣٠١٠١٠١٠٠٠٠٠٠١'), isTrue);
      expect(Validators.isValidNationalId('3010101000000'), isFalse);
    });
  });

  group('Arabic helpers', () {
    test('digits', () => expect(ar(250), '٢٥٠'));

    test('next weekday', () {
      // Sunday 6 Dec 2026 -> Friday 11 Dec 18:00
      final next = nextWeekdayAt(
        DateTime(2026, 12, 6, 10),
        weekday: DateTime.friday,
        hour: 18,
        minute: 0,
      );
      expect(next, DateTime(2026, 12, 11, 18));
    });
  });
}
