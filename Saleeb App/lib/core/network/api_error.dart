import 'package:dio/dio.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/network/dio_client.dart';

/// The backend's error envelope (RFC 7807 + `code` + `errors`):
/// `{ "status": 401, "code": "invalid_credentials", "title": "...",
///    "errors": { "field": ["message"] } }`.
final class ApiError {
  const ApiError({
    required this.status,
    required this.code,
    required this.message,
    this.fields = const {},
  });

  final int status;

  /// Machine readable code (`invalid_credentials`, `locked`, `duplicate_phone`,
  /// `concurrency_conflict`, `validation_failed`, ...). Empty when unknown.
  final String code;
  final String message;

  /// Field name (camelCase) -> messages, for validation errors.
  final Map<String, List<String>> fields;

  /// Reads the envelope out of [error]; `null` for transport errors that never
  /// reached the server (timeouts, no connection).
  static ApiError? from(DioException error) {
    final response = error.response;
    if (response == null) return null;
    final data = response.data;
    if (data is! Map) {
      return ApiError(status: response.statusCode ?? 0, code: '', message: '');
    }
    final raw = data['errors'];
    final fields = <String, List<String>>{};
    if (raw is Map) {
      raw.forEach((k, v) {
        fields['$k'] = v is List ? v.map((e) => '$e').toList() : ['$v'];
      });
    }
    return ApiError(
      status: (data['status'] as num?)?.toInt() ?? response.statusCode ?? 0,
      code: '${data['code'] ?? ''}',
      message: '${data['title'] ?? data['detail'] ?? ''}',
      fields: fields,
    );
  }

  bool hasField(String name) => fields.containsKey(name);
}

/// Maps the backend's error envelope and transport errors to a [Failure] for
/// feature repositories, so each one only maps its own business codes.
Failure apiFailure(Object error, {Failure? Function(ApiError api)? business}) {
  if (error is DioException) {
    final api = ApiError.from(error);
    if (api != null) {
      final mapped = business?.call(api);
      if (mapped != null) return mapped;
      if (api.status == 400 || api.status == 422) {
        return ValidationFailure(api.fields.values.expand((e) => e).firstOrNull ?? api.message);
      }
      if (api.status == 403 && api.code == 'interaction_disabled') {
        return const InteractionDisabledFailure();
      }
      if (api.status == 401 || api.status == 403) return const UnauthorizedFailure();
      if (api.status == 404) return NotFoundFailure(api.message.isEmpty ? null : api.message);
      if (api.status == 409) return ValidationFailure(api.message);
    }
    return DioClient.mapError(error);
  }
  return UnexpectedFailure(error);
}

/// The API has no endpoint (yet) for this operation. Never faked locally.
final class ApiUnsupportedFailure extends Failure {
  const ApiUnsupportedFailure(this.operation);

  final String operation;

  @override
  List<Object?> get props => [operation];
}
