import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/logging/log_level.dart' as app_log;
import 'package:saleeb_app/core/logging/providers/talker_logger_provider.dart';
import 'package:saleeb_app/core/logging/talker_service.dart';
import 'package:talker_flutter/talker_flutter.dart';

void main() {
  final provider = TalkerLoggerProvider();

  setUp(() => TalkerService.instance.cleanHistory());

  test('Talker history keeps structured application logs searchable', () {
    provider.log(app_log.LogLevel.info, 'startup ready');

    expect(TalkerService.instance.history.text(), contains('startup ready'));
  });

  test('diagnostic history redacts credentials and personal identifiers', () {
    provider.log(
      app_log.LogLevel.info,
      '{"password":"private-pass", "accessToken":"private-token", '
      '"qrPayload":"private-qr-payload", '
      '"nationalId":"12345678901234", "email":"person@example.test", '
      '"phone":"01012345678"}',
    );

    final history = TalkerService.instance.history.text();
    expect(history, isNot(contains('private-pass')));
    expect(history, isNot(contains('private-token')));
    expect(history, isNot(contains('private-qr-payload')));
    expect(history, isNot(contains('12345678901234')));
    expect(history, isNot(contains('person@example.test')));
    expect(history, isNot(contains('01012345678')));
    expect(history, contains('***'));
  });
}
