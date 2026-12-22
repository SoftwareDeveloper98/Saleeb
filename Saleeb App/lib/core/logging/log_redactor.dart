import 'dart:convert';

/// Makes log payloads safer to print: credentials, tokens and signed QR
/// payloads are replaced with [mask], and long values are truncated (1000
/// characters by default, like the template's logging interceptor).
abstract final class LogRedactor {
  LogRedactor._();

  static const int defaultMaxLength = 1000;
  static const String mask = '***';

  static const Set<String> _sensitiveKeys = <String>{
    'authorization',
    'proxyauthorization',
    'cookie',
    'setcookie',
    'password',
    'currentpassword',
    'newpassword',
    'confirmpassword',
    'temporarypassword',
    'generatedpassword',
    'refreshtoken',
    'accesstoken',
    'idtoken',
    'qrpayload',
    'qrtoken',
    'token',
    'secret',
    'clientsecret',
    'apikey',
    'xapikey',
    // Personal identifiers are sensitive in diagnostic exports as well.
    'nationalid',
    'email',
    'phone',
    'phonenumber',
    'mobile',
    'mobilephone',
  };

  /// True for header/body field names that may carry credentials.
  static bool isSensitiveKey(String key) {
    final normalized = key.toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9]'),
      '',
    );
    if (normalized.isEmpty) return false;
    return _sensitiveKeys.contains(normalized) ||
        normalized.contains('password') ||
        normalized.contains('token') ||
        normalized.contains('secret');
  }

  /// True when [uri] carries credentials in user-info, in a query parameter
  /// such as `access_token`, `password`, `secret` or `apiKey`, or in an
  /// implicit-flow fragment (`#access_token=...`).
  static bool hasSensitiveUrl(Uri uri) =>
      uri.userInfo.isNotEmpty ||
      uri.queryParametersAll.keys.any(isSensitiveKey) ||
      _fragmentHasSensitiveKey(uri.fragment);

  /// [uri] as a string with credentials masked (user-info, sensitive query
  /// values, bearer tokens/JWTs) while keeping the path and harmless query
  /// parameters readable.
  static String url(Uri uri) {
    if (!hasSensitiveUrl(uri)) return text(uri.toString());
    var raw = uri.toString();
    if (uri.userInfo.isNotEmpty) {
      raw = raw.replaceFirstMapped(
        RegExp(r'^([a-zA-Z][a-zA-Z0-9+.-]*://)[^/@]+@'),
        (match) => '${match.group(1)}$mask@',
      );
    }
    raw = _maskQueryCredentials(raw);
    return text(raw);
  }

  static bool _fragmentHasSensitiveKey(String fragment) {
    if (fragment.isEmpty || !fragment.contains('=')) return false;
    for (final part in fragment.split('&')) {
      final index = part.indexOf('=');
      if (index <= 0) continue;
      final key = _decodeQueryKey(part.substring(0, index));
      if (isSensitiveKey(key)) return true;
    }
    return false;
  }

  static String _decodeQueryKey(String rawKey) {
    try {
      return Uri.decodeQueryComponent(rawKey);
    } on Object catch (_) {
      return rawKey;
    }
  }

  static String _maskQueryCredentials(String raw) =>
      raw.replaceAllMapped(
        RegExp(r'([?&#])([^=&#\s]+)=([^&#\s]*)'),
        (match) {
          final rawKey = match.group(2)!;
          if (!isSensitiveKey(_decodeQueryKey(rawKey))) return match.group(0)!;
          return '${match.group(1)}$rawKey=$mask';
        },
      );

  /// Copy of [headers] with credential values masked.
  static Map<String, Object?> headers(Map<String, dynamic> headers) {
    final safe = <String, Object?>{};
    headers.forEach((key, value) {
      safe[key] = isSensitiveKey(key)
          ? mask
          : truncate('$value', maxLength: 200);
    });
    return safe;
  }

  /// JSON-like copy of [value] with sensitive fields masked.
  static Object? json(Object? value, {int depth = 0}) {
    if (depth > 8) return '<max depth>';
    if (value is Map) {
      final safe = <String, Object?>{};
      value.forEach((key, item) {
        final name = '$key';
        safe[name] = isSensitiveKey(name)
            ? mask
            : json(item, depth: depth + 1);
      });
      return safe;
    }
    if (value is Iterable) {
      return <Object?>[for (final item in value) json(item, depth: depth + 1)];
    }
    if (value is String) return text(value);
    if (value is num || value is bool || value == null) return value;
    return truncate(text('$value'), maxLength: 300);
  }

  /// Converts a request/response payload into a masked, truncated string.
  static String body(Object? body, {int maxLength = defaultMaxLength}) {
    if (body == null) return '(empty)';
    if (body is List<int>) return '<binary ${body.length} bytes>';
    Object? normalized = body;
    if (body is String) {
      final trimmed = body.trim();
      if (trimmed.isEmpty) return '(empty)';
      try {
        normalized = jsonDecode(trimmed);
      } on FormatException {
        return truncate(text(body), maxLength: maxLength);
      }
    }
    final safe = json(normalized);
    final encoded = safe is String
        ? safe
        : jsonEncode(
            safe,
            toEncodable: (Object? value) => truncate(text('$value')),
          );
    return truncate(text(encoded), maxLength: maxLength);
  }

  /// Masks bearer/basic tokens, JWTs, credential headers, credential-looking
  /// JSON pairs and query-string credentials in free text.
  static String text(String value) {
    var safe = value
        .replaceAllMapped(
          RegExp(
            r'\b(Bearer|Basic)\s+[A-Za-z0-9._~+/=\-]+',
            caseSensitive: false,
          ),
          (match) => '${match.group(1)} $mask',
        )
        .replaceAll(
          RegExp(r'eyJ[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}'),
          mask,
        );
    safe = safe.replaceAllMapped(
      RegExp(
        r'^([ \t]*(?:authorization|proxy-authorization|cookie|set-cookie|'
        r'x-api-key)[ \t]*:[ \t]*).*$',
        multiLine: true,
        caseSensitive: false,
      ),
      (match) => '${match.group(1)}$mask',
    );
    safe = safe.replaceAllMapped(
      RegExp(
        r'''("(?:password|currentPassword|newPassword|confirmPassword|'''
        r'''temporaryPassword|refreshToken|accessToken|idToken|qrPayload|qrToken|token|'''
        r'''secret|clientSecret|apiKey|authorization|cookie|setCookie|'''
        r'''proxyAuthorization|xApiKey|nationalId|email|phone|phoneNumber|'''
        r'''mobile|mobilePhone)"\s*:\s*)"[^"]*"''',
        caseSensitive: false,
      ),
      (match) => '${match.group(1)}"$mask"',
    );
    return _maskQueryCredentials(safe);
  }

  /// Truncates [value] to [maxLength] characters.
  static String truncate(
    String value, {
    int maxLength = defaultMaxLength,
  }) {
    if (value.length <= maxLength) return value;
    final dropped = value.length - maxLength;
    return '${value.substring(0, maxLength)}... [truncated $dropped chars]';
  }
}
