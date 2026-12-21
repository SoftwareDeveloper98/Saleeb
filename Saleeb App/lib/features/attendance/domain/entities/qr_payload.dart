import 'package:equatable/equatable.dart';

/// The text encoded in a student's QR code.
///
///     saleeb://attendance?v=1&sid=STU-0001&iat=1765039200&n=482913
///
/// * `sid` - opaque student id (no names, phones or other personal data)
/// * `iat` - issued-at, epoch seconds (the code expires shortly after)
/// * `n`   - random nonce
///
/// MOCK ONLY: there is no signature. The real backend must issue a signed,
/// short-lived token and verify it server-side; only [parse]/[encode] and the
/// repository change, not the UI.
class QrPayload extends Equatable {
  const QrPayload({
    required this.studentId,
    required this.issuedAt,
    required this.nonce,
    this.token,
  });

  static const scheme = 'osrety';
  static const legacyScheme = 'saleeb';
  static const host = 'attendance';
  static const version = '1';

  final String studentId;
  final DateTime issuedAt;
  final String nonce;

  /// The server-signed token exactly as scanned (`{studentId}.{iat}.{nonce}.{signature}`).
  /// When present it is what the API verifies; the client never trusts it.
  final String? token;

  String encode() {
    if (token != null) return token!;
    final uri = Uri(
      scheme: scheme,
      host: host,
      queryParameters: {
        'v': version,
        'sid': studentId,
        'iat': '${issuedAt.millisecondsSinceEpoch ~/ 1000}',
        'n': nonce,
      },
    );
    return uri.toString();
  }

  /// Returns `null` for anything that is not a well-formed Saleeb QR.
  static QrPayload? parse(String raw) {
    final signed = _parseSigned(raw.trim());
    if (signed != null) return signed;
    final uri = Uri.tryParse(raw.trim());
    if (uri == null ||
        (uri.scheme != scheme && uri.scheme != legacyScheme) ||
        uri.host != host) {
      return null;
    }
    final params = uri.queryParameters;
    if (params['v'] != version) return null;
    final sid = params['sid'];
    final iat = int.tryParse(params['iat'] ?? '');
    final nonce = params['n'];
    if (sid == null ||
        sid.isEmpty ||
        iat == null ||
        nonce == null ||
        nonce.isEmpty) {
      return null;
    }
    return QrPayload(
      studentId: sid,
      issuedAt: DateTime.fromMillisecondsSinceEpoch(iat * 1000),
      nonce: nonce,
    );
  }

  /// Server token: `{studentId:N}.{iat}.{nonce}.{hmac}`.
  static QrPayload? _parseSigned(String raw) {
    final parts = raw.split('.');
    if (parts.length != 4 || parts.any((p) => p.isEmpty)) return null;
    final id = parts[0];
    final iat = int.tryParse(parts[1]);
    if (iat == null || !RegExp(r'^[0-9a-fA-F]{32}$').hasMatch(id)) return null;
    final guid = '${id.substring(0, 8)}-${id.substring(8, 12)}-${id.substring(12, 16)}-${id.substring(16, 20)}-${id.substring(20)}'.toLowerCase();
    return QrPayload(studentId: guid, issuedAt: DateTime.fromMillisecondsSinceEpoch(iat * 1000), nonce: parts[2], token: raw);
  }

  @override
  List<Object?> get props => [studentId, issuedAt, nonce, token];
}
