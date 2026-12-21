import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/family_content/domain/content_core.dart';

/// A family's approval policy and its content audit trail.
///
/// Implemented by the remote data source and consumed by presentation through
/// this interface (never by importing the data class).
abstract interface class ContentPolicyRepository {
  Future<Result<ApprovalPolicy>> policy(String familyId);
  Future<Result<ApprovalPolicy>> setPolicy(String familyId, ApprovalPolicy policy);
  Future<Result<List<ContentAuditEntry>>> audit(String familyId, {ContentKind? kind});
}
