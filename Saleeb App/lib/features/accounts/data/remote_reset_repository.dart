import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/accounts/domain/account_models.dart';
import 'package:saleeb_app/features/accounts/domain/reset_repository.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

/// Forgotten-password requests against `api/v1/password-resets`. The server
/// files requests without revealing whether an account exists, computes who
/// may process a request from the current assignments, and returns a temporary
/// password once.
class RemoteResetRepository implements ResetRepository {
  RemoteResetRepository(this._dio);

  final Dio _dio;
  final ValueNotifier<int> _changes = ValueNotifier(0);

  @override
  Listenable get changes => _changes;

  Future<Result<T>> _run<T>(Future<T> Function() body) async {
    try {
      return Result.ok(await body());
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }

  static Map<String, dynamic> _m(Object? v) => Map<String, dynamic>.from(v as Map);
  static DateTime _dt(Object? v) => DateTime.tryParse('$v')?.toUtc() ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  static List<String> _names(Object? v) => [for (final e in (v as List? ?? const [])) '$e'];

  static ResetRequest _request(Map<String, dynamic> j) => ResetRequest(
        id: '${j['id']}',
        targetUserId: '${j['targetUserId']}',
        targetName: '${j['targetName']}',
        targetAccountId: '${j['targetAccountId']}',
        targetRole: UserRole.fromId(j['targetRole'] as String?),
        status: ResetStatus.values.firstWhere((s) => s.name == j['status'], orElse: () => ResetStatus.pending),
        requestedAt: _dt(j['requestedAt']),
        identifierType: '${j['identifierType'] ?? ''}',
        familyName: '${j['familyName'] ?? ''}',
        stageName: '${j['stageName'] ?? ''}',
        groupName: '${j['groupName'] ?? ''}',
        familyNameEn: '${j['familyNameEn'] ?? ''}',
        stageNameEn: '${j['stageNameEn'] ?? ''}',
        groupNameEn: '${j['groupNameEn'] ?? ''}',
        managerNames: _names(j['managerNames']),
        handlerNames: _names(j['handlerNames']),
        processedAt: j['processedAt'] == null ? null : _dt(j['processedAt']),
        processedByName: j['processedByName'] as String?,
        resolution: j['resolution'] as String?,
        notes: [for (final n in (j['notes'] as List? ?? const [])) ResetNote(at: _dt((n as Map)['at']), byName: '${n['byName']}', text: '${n['text']}')],
        canProcess: j['canProcess'] == true,
        expiresAt: j['expiresAt'] == null ? null : _dt(j['expiresAt']),
      );

  Future<Result<void>> _post(String path, {Object? data}) => _run<void>(() async {
        await _dio.post<void>(path, data: data);
        _changes.value++;
      });

  @override
  Future<Result<void>> submit({required String identifier, required bool studentMode}) => _run<void>(() async {
        await _dio.post<void>('password-resets', data: {'identifier': identifier, 'studentMode': studentMode});
      });

  @override
  Future<Result<List<ResetRequest>>> list(AppUser actor, {ResetStatus? status, String query = ''}) => _run(() async {
        final d = (await _dio.get<List<dynamic>>('password-resets', queryParameters: {if (status != null) 'status': status.name, if (query.isNotEmpty) 'q': query})).data!;
        return [for (final j in d) _request(_m(j))];
      });

  @override
  Future<Result<ResetRequest>> detail(AppUser actor, String id) => _run(() async => _request(_m((await _dio.get<dynamic>('password-resets/$id')).data)));

  @override
  Future<Result<int>> pendingCount(AppUser actor) => _run(() async => ((await _dio.get<Map<String, dynamic>>('password-resets/pending-count')).data!['count'] as num).toInt());

  @override
  Future<Result<void>> startReview(AppUser actor, String id) => _post('password-resets/$id/review');

  @override
  Future<Result<void>> approve(AppUser actor, String id) => _post('password-resets/$id/approve');

  @override
  Future<Result<void>> reject(AppUser actor, String id, {String note = ''}) => _post('password-resets/$id/reject', data: {'note': note});

  @override
  Future<Result<void>> setPassword(AppUser actor, String id, String newPassword) => _post('password-resets/$id/set-password', data: {'password': newPassword});

  @override
  Future<Result<String>> generateTemporary(AppUser actor, String id) => _run(() async {
        final d = (await _dio.post<Map<String, dynamic>>('password-resets/$id/temporary')).data!;
        _changes.value++;
        return '${d['password']}';
      });

  @override
  Future<Result<void>> addNote(AppUser actor, String id, String text) => _post('password-resets/$id/notes', data: {'text': text});

  @override
  Future<Result<void>> cancel(AppUser actor, String id) => _post('password-resets/$id/cancel');

  @override
  Future<Result<List<ResetAuditEntry>>> history(AppUser actor, String id) => _run(() async {
        final d = (await _dio.get<List<dynamic>>('password-resets/$id/history')).data!;
        return [for (final j in d) ResetAuditEntry(id: '${(j as Map)['id']}', requestId: id, actorName: '${j['actorName']}', action: '${j['action']}', at: _dt(j['at']), detail: '${j['detail'] ?? ''}')];
      });
}
