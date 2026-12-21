import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/features/attendance/domain/entities/qr_payload.dart';

void main() {
  group('QrPayload', () {
    final payload = QrPayload(
      studentId: 'STU-0001',
      issuedAt: DateTime.fromMillisecondsSinceEpoch(1765039200 * 1000),
      nonce: '482913',
    );

    test('encode/parse round trip', () {
      final parsed = QrPayload.parse(payload.encode());
      expect(parsed, payload);
    });

    test('contains only an opaque id, timestamp and nonce', () {
      final text = payload.encode();
      expect(text, startsWith('saleeb://attendance?'));
      expect(text, contains('sid=STU-0001'));
      expect(text, isNot(contains('مينا')));
    });

    test('rejects foreign or malformed codes', () {
      expect(QrPayload.parse('hello'), isNull);
      expect(QrPayload.parse('https://example.com'), isNull);
      expect(
        QrPayload.parse('saleeb://attendance?v=2&sid=A&iat=1&n=1'),
        isNull,
      );
      expect(QrPayload.parse('saleeb://attendance?v=1&sid=&iat=1&n=1'), isNull);
      expect(
        QrPayload.parse('saleeb://attendance?v=1&sid=A&iat=x&n=1'),
        isNull,
      );
      expect(QrPayload.parse('saleeb://attendance?v=1&sid=A&iat=1'), isNull);
    });
  });
}
