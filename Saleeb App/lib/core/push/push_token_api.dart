import 'package:dio/dio.dart';

/// Authenticated backend operations for the current installation's FCM token.
/// This deliberately never stores or logs the bearer/registration token.
class PushTokenApi {
  const PushTokenApi(this._dio);

  final Dio _dio;

  Future<void> register({required String token, required String platform}) async {
    await _dio.put<void>('notifications/device-token', data: {
      'token': token,
      'platform': platform,
    });
  }

  Future<void> unregister(String token) async {
    await _dio.post<void>(
      'notifications/device-token/remove',
      data: {'token': token},
    );
  }
}
