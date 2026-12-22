import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/push/push_token_api.dart';

import '../../helpers/test_harness.dart';

void main() {
  late FakeApi api;
  late PushTokenApi tokenApi;

  setUp(() {
    api = FakeApi();
    tokenApi = PushTokenApi(testDio(api, token: 'test-access-token'));
  });

  test('register upserts token and platform through authenticated API', () async {
    api.noContent('PUT', 'notifications/device-token');

    await tokenApi.register(token: 'opaque-fcm-token-value', platform: 'android');

    final request = api.last('PUT', 'notifications/device-token');
    expect(FakeApi.bodyOf(request), {
      'token': 'opaque-fcm-token-value',
      'platform': 'android',
    });
    expect(request.headers['Authorization'], 'Bearer test-access-token');
  });

  test('unregister uses the authenticated owner-scoped delete route', () async {
    api.noContent('POST', 'notifications/device-token/remove');

    await tokenApi.unregister('opaque-fcm-token-value');

    final request = api.last('POST', 'notifications/device-token/remove');
    expect(FakeApi.bodyOf(request), {'token': 'opaque-fcm-token-value'});
    expect(request.headers['Authorization'], 'Bearer test-access-token');
  });
}
