import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/legal/domain/entities/legal_document.dart';

/// Published legal documents and versioned consent records.
abstract interface class LegalRepository {
  /// The current legal documents and their versions (`GET api/v1/legal/documents`).
  Future<Result<List<LegalDocument>>> documents();

  /// Records the signed-in user's acceptance of the current legal version.
  Future<Result<void>> acceptConsent({
    required String version,
    String? guardianName,
    String? guardianPhone,
  });
}
