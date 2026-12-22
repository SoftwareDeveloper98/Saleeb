import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/network/api_error.dart';

void main() {
  test('maps family-disabled interaction response to a distinct failure', () {
    final request = RequestOptions(path: '/community/interaction/reel/id/share');
    final response = Response<dynamic>(
      requestOptions: request,
      statusCode: 403,
      data: {
        'status': 403,
        'code': 'interaction_disabled',
        'title': 'This interaction is switched off for students in your family.',
      },
    );
    final error = DioException(
      requestOptions: request,
      response: response,
      type: DioExceptionType.badResponse,
    );

    expect(apiFailure(error), isA<InteractionDisabledFailure>());
  });

  test('keeps other authorization responses generic', () {
    final request = RequestOptions(path: '/restricted');
    final error = DioException(
      requestOptions: request,
      response: Response<dynamic>(
        requestOptions: request,
        statusCode: 403,
        data: {'status': 403, 'code': 'forbidden', 'title': 'Forbidden'},
      ),
      type: DioExceptionType.badResponse,
    );

    expect(apiFailure(error), isA<UnauthorizedFailure>());
  });
}
