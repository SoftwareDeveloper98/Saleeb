import 'package:equatable/equatable.dart';

/// A published legal document (Privacy Policy, Terms of Use, Community Standards).
class LegalDocument extends Equatable {
  const LegalDocument({
    required this.key,
    required this.titleEn,
    required this.titleAr,
    required this.path,
    required this.version,
  });

  final String key;
  final String titleEn;
  final String titleAr;
  final String path;
  final String version;

  static const privacyKey = 'privacy';
  static const termsKey = 'terms';
  static const communityStandardsKey = 'community-standards';

  /// Fallback used before the server catalogue is loaded. The backend
  /// `Legal:Version` setting defaults to the same value.
  static const currentVersion = '2026-12-23';

  static const allKeys = [privacyKey, termsKey, communityStandardsKey];

  String title(bool arabic) => arabic ? titleAr : titleEn;

  @override
  List<Object?> get props => [key, titleEn, titleAr, path, version];
}
