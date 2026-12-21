import 'package:saleeb_app/core/utils/validators.dart';

/// How a typed login/recovery identifier is read.
enum IdentifierKind { email, phone, id }

/// Recognises the identifier type from what the person typed, so one input
/// field serves email, phone number and unique ID.
abstract final class AccountIdentifiers {
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _phoneChars = RegExp(r'^\+?[\d\s\-]+$');

  static IdentifierKind classify(String raw) {
    final v = raw.trim();
    if (v.contains('@')) return IdentifierKind.email;
    if (_phoneChars.hasMatch(v) && v.replaceAll(RegExp(r'\D'), '').length >= 10) return IdentifierKind.phone;
    return IdentifierKind.id;
  }

  static String normalize(IdentifierKind kind, String raw) => switch (kind) {
    IdentifierKind.email => raw.trim().toLowerCase(),
    IdentifierKind.phone => Validators.normalizePhone(raw.trim()),
    IdentifierKind.id => raw.trim().toUpperCase(),
  };

  static bool isValidEmail(String v) => _email.hasMatch(v.trim());

  static bool isValidPhone(String v) => Validators.isValidEgyptianMobile(Validators.normalizePhone(v.trim()));

  /// IDs: letters, digits and dashes, 3-24 chars.
  static bool isValidId(String v) => RegExp(r'^[A-Za-z0-9\-]{3,24}$').hasMatch(v.trim());
}
