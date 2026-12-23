import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/performance/paging.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/accounts/domain/account_models.dart';
import 'package:saleeb_app/features/accounts/domain/accounts_repository.dart';
import 'package:saleeb_app/features/accounts/domain/user_export.dart';
import 'package:saleeb_app/features/accounts/domain/user_profile.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

/// Account administration against `api/v1/accounts` (+ org lookups). The server
/// decides who may create/see/edit whom; this class only maps shapes.
///
/// Backed by the API: listing/detail/create/update, status, temporary/reset
/// password, soft delete, bulk reassignment (`accounts/reassign`), audited
/// copy/export (`accounts/copy-log`) and the account audit log
/// (`accounts/history`).
class RemoteAccountsRepository implements AccountsRepository {
  RemoteAccountsRepository(this._dio);

  final Dio _dio;
  final ValueNotifier<int> _changes = ValueNotifier(0);

  @override
  Listenable get changes => _changes;

  Future<Result<T>> _run<T>(Future<T> Function() body) async {
    try {
      return Result.ok(await body());
    } on Failure catch (f) {
      return Result.err(f);
    } on Object catch (e) {
      return Result.err(apiFailure(e, business: (api) => switch (api.code) {
            'duplicate_phone' => const ValidationFailure('accounts.err.phone'),
            'duplicate_email' => const ValidationFailure('accounts.err.email'),
            'duplicate_account_id' => const ValidationFailure('accounts.err.accountId'),
            _ => null,
          }));
    }
  }

  static AccountRow rowFrom(Map<String, dynamic> j) {
    final groups = [for (final g in (j['groupNames'] as List? ?? const [])) '$g'];
    final groupsEn = [for (final g in (j['groupNamesEn'] as List? ?? const [])) '$g'];
    return AccountRow(
      id: '${j['id']}',
      accountId: '${j['accountId'] ?? ''}',
      fullName: '${j['fullName']}',
      role: UserRole.fromId(j['role'] as String?),
      active: j['active'] == true,
      email: j['email'] as String?,
      phone: j['phone'] as String?,
      familyId: j['familyId'] as String?,
      familyName: '${j['familyName'] ?? ''}',
      familyNameEn: '${j['familyNameEn'] ?? ''}',
      placement: groups.join(tr('common.listSeparator')),
      mustChangePassword: j['mustChangePassword'] == true,
      canEdit: true,
      groupNames: groups,
      groupNamesEn: groupsEn,
    );
  }

  Map<String, dynamic> _q(AccountQuery q, {int page = 1, int size = 100}) => {
        'page': page,
        'pageSize': size,
        if (q.search.trim().isNotEmpty) 'q': q.search.trim(),
        if (q.role != null) 'role': q.role!.id,
        if (q.familyId != null) 'familyId': q.familyId,
        if (q.groupId != null) 'groupId': q.groupId,
        if (q.active != null) 'active': q.active,
      };

  Future<List<Map<String, dynamic>>> _pages(String path, {Map<String, dynamic>? query}) async {
    final out = <Map<String, dynamic>>[];
    for (var page = 1; page <= 100; page++) {
      final d = (await _dio.get<Map<String, dynamic>>(path, queryParameters: {...?query, 'page': page, 'pageSize': 100})).data!;
      out.addAll([for (final e in (d['items'] as List)) (e as Map).cast<String, dynamic>()]);
      if (d['hasNext'] != true) break;
    }
    return out;
  }

  @override
  Future<Result<List<AccountRow>>> list(AppUser actor, {AccountQuery query = const AccountQuery()}) =>
      _run(() async => [for (final r in await _pages('accounts', query: {..._q(query)}..remove('page')..remove('pageSize'))) rowFrom(r)]);

  @override
  Future<Result<PageResult<AccountRow>>> page(AppUser actor, AccountQuery query, PageRequest request) => _run(() async {
        final page = request.cursor != null ? int.tryParse(request.cursor!) ?? 1 : request.page;
        final d = (await _dio.get<Map<String, dynamic>>('accounts', queryParameters: _q(query.copyWith(search: request.query.isNotEmpty ? request.query : query.search), page: page, size: request.size))).data!;
        final next = d['hasNext'] == true;
        return PageResult<AccountRow>([for (final r in (d['items'] as List)) rowFrom((r as Map).cast())], nextCursor: next ? '${page + 1}' : null, hasMore: next, total: (d['totalCount'] as num?)?.toInt());
      });

  @override
  Future<Result<AccountFacets>> facets(AppUser actor, {String? familyId, UserRole? role}) => _run(() async {
        final rows = await _pages('accounts', query: {'familyId': ?familyId, if (role != null) 'role': role.id});
        return AccountFacets.fromRows([for (final r in rows) rowFrom(r)]);
      });

  @override
  Future<Result<AccountFormOptions>> options(AppUser actor) => _run(() async {
        final families = [for (final f in await _pages('families')) OrgOption('${f['id']}', localizedText('${f['name']}', '${f['nameEn'] ?? ''}'))];
        final stages = <OrgOption>[];
        final groups = <OrgOption>[];
        for (final f in families) {
          for (final s in ((await _dio.get<List<dynamic>>('families/${f.id}/stages')).data!)) {
            final m = (s as Map).cast<String, dynamic>();
            stages.add(OrgOption('${m['id']}', localizedText('${m['name']}', '${m['nameEn'] ?? ''}'), parentId: f.id));
          }
          for (final g in await _pages('families/${f.id}/groups')) {
            groups.add(OrgOption('${g['id']}', localizedText('${g['name']}', '${g['nameEn'] ?? ''}'), parentId: '${g['stageId']}', extra: [f.id]));
          }
        }
        final servants = [
          for (final s in await _pages('accounts', query: {'role': 'servant'})) OrgOption('${s['id']}', '${s['fullName']}', parentId: s['familyId'] as String?, extra: const []),
        ];
        final roles = switch (actor.role) {
          UserRole.admin => UserRole.values.where((r) => r != UserRole.admin).toList(),
          UserRole.secretary => [UserRole.assistantSecretary, UserRole.servant, UserRole.student],
          UserRole.assistantSecretary => [UserRole.servant, UserRole.student],
          UserRole.servant => [UserRole.student],
          UserRole.student => <UserRole>[],
        };
        final fixed = actor.role == UserRole.admin ? null : actor.familyId;
        return AccountFormOptions(roles: roles, families: fixed == null ? families : [for (final f in families) if (f.id == fixed) f], stages: stages, groups: groups, servants: servants, fixedFamilyId: fixed, fixedServantId: actor.role == UserRole.servant ? actor.id : null);
      });

  @override
  Future<Result<CreatedAccount>> create(AppUser actor, AccountDraft d) => _run(() async {
        final fam = d.familyId ?? actor.familyId;
        final res = (await _dio.post<Map<String, dynamic>>('accounts', data: {
          'role': d.role.id,
          'fullName': d.fullName.trim(),
          'phone': d.phone.trim(),
          'email': d.email.trim().isEmpty ? null : d.email.trim(),
          'accountId': d.accountId.trim().isEmpty ? null : d.accountId.trim(),
          'password': d.password.isEmpty ? null : d.password,
          'familyId': fam,
          'groupId': d.groupId,
          'groupIds': d.groupIds.isEmpty ? null : d.groupIds,
          'active': d.active,
          'nationalId': d.nationalId.trim().isEmpty ? null : ProfileValidator.digits(d.nationalId),
          'birthDate': d.birthDate?.toIso8601String(),
          'whatsAppPhone': d.whatsAppPhone.trim().isEmpty ? null : ProfileValidator.digits(d.whatsAppPhone),
          'confessionFather': d.confessionFather.trim(),
          'confessionChurch': d.confessionChurch.trim(),
          'isDeacon': d.isDeacon,
          'outsideArea': d.outsideArea,
          'registrationNotes': d.registrationNotes.trim().isEmpty ? null : d.registrationNotes.trim(),
          'address': d.address.toJson(),
          'serviceClass': d.serviceClass.trim().isEmpty ? null : d.serviceClass.trim(),
          'serviceClassYear': d.serviceClassYear.trim().isEmpty ? null : d.serviceClassYear.trim(),
        })).data!;
        _changes.value++;
        return CreatedAccount(
          id: '${res['id']}',
          accountId: '${res['accountId']}',
          fullName: '${res['fullName']}',
          role: UserRole.fromId(res['role'] as String?),
          nationalId: '${res['nationalId']}',
          initialPassword: res['generatedPassword'] as String?,
        );
      });

  Future<Map<String, dynamic>> _detail(String id) async => (await _dio.get<Map<String, dynamic>>('accounts/$id')).data!;

  @override
  Future<Result<UserDetails>> details(AppUser actor, String userId) => _run(() async {
        final d = await _detail(userId);
        final row = rowFrom((d['row'] as Map).cast());
        final birth = DateTime.tryParse('${d['birthDate'] ?? ''}');
        final nid = d['nationalId'] as String?;
        return UserDetails(
          row: row,
          profile: UserProfile(
            userId: row.id,
            fullName: row.fullName,
            birthDate: birth,
            phone: row.phone ?? '',
            nationalId: nid ?? '',
            confessionFather: '${d['confessionFather'] ?? ''}',
            confessionChurch: '${d['confessionChurch'] ?? ''}',
            isDeacon: d['isDeacon'] == true,
            inServiceArea: d['outsideArea'] != true,
            notes: '${d['registrationNotes'] ?? d['bio'] ?? ''}',
            address: UserAddress.fromJson((d['address'] as Map?)?.cast<String, dynamic>()),
            fatherPhone: '${d['fatherPhone'] ?? ''}',
            motherPhone: '${d['motherPhone'] ?? ''}',
            whatsAppPhone: '${d['whatsAppPhone'] ?? ''}',
            serviceClass: '${d['serviceClass'] ?? ''}',
            serviceClassYear: '${d['serviceClassYear'] ?? ''}',
            talents: [for (final t in (d['talents'] as List? ?? const [])) '$t'],
            confessionFatherEn: '${d['confessionFatherEn'] ?? ''}',
            confessionChurchEn: '${d['confessionChurchEn'] ?? ''}',
            bioEn: '${d['bioEn'] ?? ''}',
          ),
          isSelf: row.id == actor.id,
          familyName: row.familyName,
          familyNameEn: row.familyNameEn,
          stageNames: const [],
          groupNames: row.groupNames,
          groupNamesEn: row.groupNamesEn,
          secretaryName: '',
          assistantNames: const [],
          servantNames: const [],
          canEditProfile: !(row.id == actor.id && actor.isStudent),
          canEditSensitive: actor.role.index >= UserRole.secretary.index,
          canViewNationalId: nid != null,
          canViewNotes: false,
          canCopy: false,
          canSetStatus: row.id != actor.id,
          copyIncludesSensitive: false,
          editableFields: row.id == actor.id
              ? ProfileField.selfEditable
              : const {
                  ProfileField.fullName, ProfileField.birthDate, ProfileField.phone, ProfileField.nationalId,
                  ProfileField.confessionFather, ProfileField.confessionChurch, ProfileField.isDeacon,
                  ProfileField.attendsRegularly, ProfileField.inServiceArea, ProfileField.notes, ProfileField.address,
                  ProfileField.fatherPhone, ProfileField.motherPhone, ProfileField.whatsAppPhone, ProfileField.serviceClass, ProfileField.serviceClassYear, ProfileField.talents,
                },
        );
      });

  @override
  Future<Result<void>> updateProfile(AppUser actor, String userId, UserProfile p) async {
    return _run(() async {
      final cur = await _detail(userId);
      final row = (cur['row'] as Map).cast<String, dynamic>();
      await _dio.put<void>('accounts/$userId', data: {
        'fullName': p.fullName.isEmpty ? row['fullName'] : p.fullName,
        'displayName': cur['displayName'],
        'phone': p.phone.isEmpty ? row['phone'] : p.phone,
        'email': row['email'],
        'avatar': cur['avatar'],
        'birthDate': p.birthDate == null ? cur['birthDate'] : p.birthDate!.toIso8601String(),
        'nationalId': p.nationalId.isEmpty ? cur['nationalId'] : p.nationalId,
        'confessionFather': p.confessionFather,
        'confessionChurch': p.confessionChurch,
        'confessionFatherEn': p.confessionFatherEn,
        'confessionChurchEn': p.confessionChurchEn,
        'bioEn': p.bioEn,
        'isDeacon': p.isDeacon,
        'outsideArea': !p.inServiceArea,
        'bio': p.notes,
        'registrationNotes': p.notes,
        'address': p.address.toJson(),
        'whatsAppPhone': p.whatsAppPhone,
        'serviceClass': p.serviceClass,
        'serviceClassYear': p.serviceClassYear,
        'fatherPhone': p.fatherPhone.trim().isEmpty ? '' : ProfileValidator.digits(p.fatherPhone),
        'motherPhone': p.motherPhone.trim().isEmpty ? '' : ProfileValidator.digits(p.motherPhone),
        'talents': p.talents,
      });
      _changes.value++;
    });
  }

  @override
  Future<Result<void>> update(AppUser actor, String userId, {String? fullName, String? email, String? phone}) => _run(() async {
        final cur = await _detail(userId);
        final row = (cur['row'] as Map).cast<String, dynamic>();
        await _dio.put<void>('accounts/$userId', data: {
          'fullName': fullName ?? row['fullName'],
          'displayName': cur['displayName'],
          'phone': phone ?? row['phone'],
          'email': email ?? row['email'],
          'avatar': cur['avatar'],
          'birthDate': cur['birthDate'],
          'nationalId': cur['nationalId'],
        });
        _changes.value++;
      });

  @override
  Future<Result<void>> setActive(AppUser actor, String userId, {required bool active}) => _run(() async {
        await _dio.put<void>('accounts/$userId/status', data: {'active': active});
        _changes.value++;
      });

  /// One request per id; the first failure stops the batch and is returned.
  @override
  Future<Result<void>> setActiveMany(AppUser actor, List<String> userIds, {required bool active}) async {
    for (final id in userIds) {
      final r = await setActive(actor, id, active: active);
      if (r.isErr) return r;
    }
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> reassignStudents(AppUser actor, List<String> studentIds, {required String groupId, required String servantId}) => _run<void>(() async {
        await _dio.post<void>('accounts/reassign', data: {'studentIds': studentIds, 'groupId': groupId});
        _changes.value++;
      });

  @override
  Future<Result<ExportResult>> export(AppUser actor, List<String> userIds, ExportFormat format, {required ExportTexts texts}) async {
    final ids = userIds.toSet().toList();
    if (ids.isEmpty) return const Result.err(ValidationFailure('prof.err.nothingSelected'));
    return _run(() async {
      // The server checks the copy permission for every account (and records the copy) before any text is built.
      var sensitive = false;
      final records = <ExportRecord>[];
      for (final id in ids) {
        final d = await details(actor, id);
        if (d.isErr) throw d.failureOrNull!;
        final det = d.valueOrNull!;
        final p = det.profile;
        final isStudent = det.row.role == UserRole.student;
        final nid = det.canViewNationalId && p.nationalId.isNotEmpty;
        sensitive = sensitive || nid;
        records.add(ExportRecord({
          ExportField.fullName: p.fullName,
          ExportField.role: texts.role(det.row.role.id),
          ExportField.accountId: det.row.accountId,
          ExportField.status: texts.status(det.row.active),
          ExportField.family: det.displayFamilyName,
          ExportField.group: det.displayGroupNames.join(', '),
          ...UserExport.profileValues(p, student: isStudent, yesNo: texts.yesNo, area: texts.area),
          if (nid) ExportField.nationalId: p.nationalId,
        }, isStudent: isStudent));
      }
      await _dio.post<void>('accounts/copy-log', data: {'ids': ids, 'format': format.name, 'sensitive': sensitive});
      final text = format == ExportFormat.table ? UserExport.table(records, texts.label) : UserExport.profilesText(records, texts.label, addressTitle: texts.addressTitle);
      return ExportResult(text: text, count: records.length, includesSensitive: sensitive);
    });
  }

  @override
  Future<Result<List<AccountAuditEntry>>> history(AppUser actor) => _run(() async {
        final d = (await _dio.get<List<dynamic>>('accounts/history')).data!;
        return [
          for (final j in d)
            AccountAuditEntry(
              id: '${(j as Map)['id']}',
              at: DateTime.tryParse('${j['at']}')?.toUtc() ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
              action: '${j['action']}'.replaceFirst('account.', ''),
              createdUserName: '${j['targetName']}',
              createdAccountId: '${j['targetAccountId']}',
              createdRole: UserRole.fromId(j['targetRole'] as String?),
              byName: '${j['actorName']}',
              detail: '${j['detail'] ?? ''}',
            ),
        ];
      });
}
