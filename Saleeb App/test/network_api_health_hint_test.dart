import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/network/api_health.dart';

void main() {
  Uri u(String s) => Uri.parse(s).resolve('/health/ready');

  test('loopback on Android points at the API and adb reverse', () {
    final h = ApiHealth.hintFor(u('http://127.0.0.1:5299/api/v1/'), DioExceptionType.connectionError, android: true);
    expect(h, contains('Start the API'));
    expect(h, contains('adb reverse tcp:5299 tcp:5299'));
  });

  test('loopback on web/desktop only asks to start the API', () {
    final h = ApiHealth.hintFor(u('http://localhost:5299/api/v1/'), DioExceptionType.connectionError, android: false);
    expect(h, isNot(contains('adb')));
  });

  test('10.0.2.2 explains it is emulator-only', () {
    expect(ApiHealth.hintFor(u('http://10.0.2.2:5299/api/v1/'), DioExceptionType.connectionTimeout, android: true), contains('only inside the Android emulator'));
  });

  test('LAN address timing out mentions the firewall and the PC address', () {
    final h = ApiHealth.hintFor(u('http://192.168.1.50:5299/api/v1/'), DioExceptionType.connectionTimeout, android: true);
    expect(h, contains('Windows Firewall'));
    expect(h, contains('192.168.1.50'));
  });
}
