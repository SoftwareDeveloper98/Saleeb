import 'package:dio/dio.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/family_content/domain/content_core.dart';
import 'package:saleeb_app/features/family_content/domain/content_policy_repository.dart';

/// A family's approval policy and its content audit trail on
/// `api/v1/families/{f}/content-policy` (policy: read by content managers,
/// changed by the administrator only; audit: needs `view_audit`).
class RemoteContentPolicyRepository implements ContentPolicyRepository {
  RemoteContentPolicyRepository(this._dio);

  final Dio _dio;

  @override
  Future<Result<ApprovalPolicy>> policy(String familyId) async {
    try {
      final r = await _dio.get<Map<String, dynamic>>('families/$familyId/content-policy');
      return Result.ok(ApprovalPolicy.fromJson(r.data));
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }

  @override
  Future<Result<ApprovalPolicy>> setPolicy(String familyId, ApprovalPolicy p) async {
    try {
      final r = await _dio.put<Map<String, dynamic>>('families/$familyId/content-policy', data: p.toJson());
      return Result.ok(ApprovalPolicy.fromJson(r.data));
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }

  @override
  Future<Result<List<ContentAuditEntry>>> audit(String familyId, {ContentKind? kind}) async {
    try {
      final r = await _dio.get<List<dynamic>>(
        'families/$familyId/content-policy/audit',
        queryParameters: {if (kind != null) 'kind': kind.name, 'limit': 30},
      );
      return Result.ok([
        for (final j in r.data!.cast<Map<String, dynamic>>())
          ContentAuditEntry(
            id: '${j['kind']}-${j['at']}-${j['action']}',
            at: DateTime.parse(j['at'] as String),
            actorId: '${j['actorId']}',
            action: '${j['action']}',
            kind: ContentKind.parse(j['kind']),
            contentId: '${j['contentId']}',
            familyId: familyId,
            from: j['from'] as String?,
            to: j['to'] as String?,
            detail: '${j['detail'] ?? ''}',
          ),
      ]);
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }
}
