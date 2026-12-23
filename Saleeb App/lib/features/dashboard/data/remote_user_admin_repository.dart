import 'package:dio/dio.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/accounts/domain/user_profile.dart';
import 'package:saleeb_app/features/dashboard/domain/user_admin.dart';

/// Dashboard user admin on top of `api/v1/accounts`. The server re-checks the
/// role hierarchy and scope. Passwords are hashed server-side.
///
/// Staff accounts may hold an admin-created custom role (`customRoleId`), and
/// student breakdown fields (guardian, confession father/church, deacon flag,
/// bio, parents' phones) saved on the account are preserved when editing
/// through the dashboard form. Deleting an account is a soft delete on the
/// server (the record stops working immediately, history stays).
class RemoteUserAdminRepository implements UserAdminRepository {
  RemoteUserAdminRepository(this._dio);

  final Dio _dio;

  Future<Result<T>> _run<T>(Future<T> Function() body) async {
    try {
      return Result.ok(await body());
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }

  Future<List<Map<String, dynamic>>> _pages(String path, {Map<String, dynamic>? query}) async {
    final out = <Map<String, dynamic>>[];
    for (var page = 1; page <= 100; page++) {
      final d = (await _dio.get<Map<String, dynamic>>(path, queryParameters: {...?query, 'page': page, 'pageSize': 100})).data!;
      out.addAll([for (final e in (d['items'] as List)) (e as Map).cast<String, dynamic>()]);
      if (d['hasNext'] != true) break;
    }
    return out;
  }

  static String? _customRoleId(Map<String, dynamic> j) {
    final v = j['customRoleId'] as String?;
    return v == null || v.isEmpty ? null : v;
  }

  static ManagedUser _user(Map<String, dynamic> j, {String? displayName}) => ManagedUser(
        id: '${j['id']}',
        role: UserRole.fromId(j['role'] as String?),
        fullName: '${j['fullName']}',
        displayName: displayName ?? '${j['displayName'] ?? j['fullName']}',
        phone: '${j['phone'] ?? ''}',
        customRoleId: _customRoleId(j),
        familyId: j['familyId'] as String?,
        active: j['active'] == true,
      );

  @override
  Future<Result<List<ManagedUser>>> list(AppUser actor) => _run(() async => [for (final r in await _pages('accounts')) _user(r)]);

  @override
  Future<Result<List<int>>> downloadImportTemplate(String format) => _run(() async {
        final response = await _dio.get<List<int>>(
          'accounts/import/template',
          queryParameters: {'format': format},
          options: Options(responseType: ResponseType.bytes),
        );
        return List<int>.from(response.data ?? const <int>[]);
      });

  Future<Map<String, dynamic>> _uploadImport(String path, List<int> bytes, String fileName) async {
    final form = FormData.fromMap({
      'file': MultipartFile.fromBytes(bytes, filename: fileName),
    });
    return (await _dio.post<Map<String, dynamic>>('accounts/$path', data: form)).data!;
  }

  @override
  Future<Result<UserImportPreview>> previewImport(List<int> bytes, String fileName) => _run(() async {
        final data = await _uploadImport('import/preview', bytes, fileName);
        final rows = (data['rows'] as List? ?? const []).map((raw) {
          final row = (raw as Map).cast<String, dynamic>();
          return UserImportPreviewRow(
            rowNumber: row['rowNumber'] as int? ?? 0,
            fullName: '${row['fullName'] ?? ''}',
            role: '${row['role'] ?? ''}',
            phone: '${row['phone'] ?? ''}',
            isValid: row['isValid'] == true,
            errors: (row['errors'] as List? ?? const []).map((e) => '$e').toList(),
          );
        }).toList();
        return UserImportPreview(
          totalRows: data['totalRows'] as int? ?? rows.length,
          validRows: data['validRows'] as int? ?? 0,
          invalidRows: data['invalidRows'] as int? ?? 0,
          rows: rows,
        );
      });

  @override
  Future<Result<UserImportOutcome>> importUsers(List<int> bytes, String fileName) => _run(() async {
        final data = await _uploadImport('import', bytes, fileName);
        final errors = (data['errors'] as List? ?? const []).map((raw) {
          final row = (raw as Map).cast<String, dynamic>();
          return UserImportFailure(
            rowNumber: row['rowNumber'] as int? ?? 0,
            fullName: '${row['fullName'] ?? ''}',
            role: '${row['role'] ?? ''}',
            phone: '${row['phone'] ?? ''}',
            email: row['email'] as String?,
            errors: (row['errors'] as List? ?? const []).map((e) => '$e').toList(),
          );
        }).toList();
        return UserImportOutcome(
          imported: data['imported'] as int? ?? 0,
          failed: data['failed'] as int? ?? errors.length,
          errors: errors,
        );
      });

  @override
  Future<Result<List<int>>> exportRealUserData(Map<String, Object?> request) => _run(() async {
        final response = await _dio.post<List<int>>(
          'accounts/export-real-data',
          data: request,
          options: Options(responseType: ResponseType.bytes),
        );
        return List<int>.from(response.data ?? const <int>[]);
      });

  @override
  Future<Result<List<PendingStudentRegistration>>> pendingRegistrations(AppUser actor) => _run(() async {
        final rows = (await _dio.get<List<dynamic>>('accounts/pending-registrations')).data ?? const [];
        return [
          for (final raw in rows)
            (() {
              final j = (raw as Map).cast<String, dynamic>();
              return PendingStudentRegistration(
                id: '${j['id']}', fullName: '${j['fullName']}', phone: '${j['phone']}',
                familyName: '${j['familyName']}', stageName: '${j['stageName']}', groupName: '${j['groupName']}',
                familyNameEn: '${j['familyNameEn'] ?? ''}', stageNameEn: '${j['stageNameEn'] ?? ''}', groupNameEn: '${j['groupNameEn'] ?? ''}',
                submittedAt: DateTime.tryParse('${j['joinedAt'] ?? ''}') ?? DateTime.now(),
                nationalId: j['nationalId'] as String?, guardianName: j['guardianName'] as String?,
                guardianPhone: j['guardianPhone'] as String?, fatherPhone: j['fatherPhone'] as String?,
                motherPhone: j['motherPhone'] as String?, confessionFather: j['confessionFather'] as String?,
                confessionChurch: j['confessionChurch'] as String?, isDeacon: j['isDeacon'] == true,
                outsideArea: j['outsideArea'] == true, whatsAppPhone: j['whatsAppPhone'] as String?,
                registrationNotes: j['registrationNotes'] as String?,
              );
            })(),
        ];
      });

  @override
  Future<Result<void>> reviewRegistration(AppUser actor, String id, {required bool approve, String? rejectionReason}) => _run(() async {
        final data = <String, Object>{'approve': approve};
        if (rejectionReason != null) data['rejectionReason'] = rejectionReason;
        await _dio.post<void>('accounts/$id/registration-review', data: data);
      });

  @override
  Future<Result<UserLookups>> lookups() => _run(() async {
        final families = await _pages('families');
        final classes = <Option>[];
        final grades = <Option>[];
        final classGrade = <String, String>{};
        final classFamily = <String, String>{};
        for (final f in families) {
          final fid = '${f['id']}';
          for (final s in ((await _dio.get<List<dynamic>>('families/$fid/stages')).data!)) {
            grades.add(Option('${(s as Map)['id']}', '${s['name']}', nameEn: '${s['nameEn'] ?? ''}'));
          }
          for (final g in await _pages('families/$fid/groups')) {
            classes.add(Option('${g['id']}', '${g['name']}', nameEn: '${g['nameEn'] ?? ''}'));
            classGrade['${g['id']}'] = '${g['stageId']}';
            classFamily['${g['id']}'] = fid;
          }
        }
        return UserLookups(grades: grades, classes: classes, families: [for (final f in families) Option('${f['id']}', '${f['name']}', nameEn: '${f['nameEn'] ?? ''}')], classGrade: classGrade, classFamily: classFamily);
      });

  @override
  Future<Result<ManagedUser>> create(AppUser actor, UserDraft d) async {
    final custom = d.customRoleId?.trim();
    final hasCustom = custom != null && custom.isNotEmpty;
    return _run(() async {
      final res = (await _dio.post<Map<String, dynamic>>('accounts', data: {
        'role': d.role.id,
        'fullName': d.fullName.trim(),
        'phone': d.phone.trim(),
        'password': d.password.isEmpty ? null : d.password,
        'familyId': d.familyId ?? actor.familyId,
        'groupId': d.classId,
        'groupIds': d.classIds.isEmpty ? null : d.classIds,
        'active': d.active,
        'guardianName': d.guardianName,
        'guardianPhone': d.guardianPhone,
        if (d.role != UserRole.admin) ...{
          if (d.birthDate != null) 'birthDate': d.birthDate!.toIso8601String(),
          if (d.nationalId.trim().isNotEmpty) 'nationalId': ProfileValidator.digits(d.nationalId),
          if (d.whatsAppPhone.trim().isNotEmpty) 'whatsAppPhone': ProfileValidator.digits(d.whatsAppPhone),
          if (d.confessionFather.trim().isNotEmpty) 'confessionFather': d.confessionFather.trim(),
          if (d.confessionChurch.trim().isNotEmpty) 'confessionChurch': d.confessionChurch.trim(),
          if (d.isDeacon) 'isDeacon': true,
          if (d.outsideArea) 'outsideArea': true,
          if (d.registrationNotes.trim().isNotEmpty) 'registrationNotes': d.registrationNotes.trim(),
          if (d.address.isNotEmpty) 'address': d.address,
          if (d.serviceClass.trim().isNotEmpty) 'serviceClass': d.serviceClass.trim(),
          if (d.serviceClassYear.trim().isNotEmpty) 'serviceClassYear': d.serviceClassYear.trim(),
        },
        if (hasCustom) 'customRoleId': custom,
      })).data!;
      return _user({
        'id': res['id'],
        'role': res['role'],
        'fullName': res['fullName'],
        'phone': d.phone,
        'familyId': d.familyId ?? actor.familyId,
        'active': d.active,
        'customRoleId': hasCustom ? custom : null,
      }, displayName: d.displayName);
    });
  }

  @override
  Future<Result<ManagedUser>> update(AppUser actor, String id, UserDraft d) async {
    return _run(() async {
      final cur = (await _dio.get<Map<String, dynamic>>('accounts/$id')).data!;
      final row = (cur['row'] as Map).cast<String, dynamic>();
      final existingCustom = _customRoleId({...row, if (cur['customRoleId'] != null) 'customRoleId': cur['customRoleId']});
      final draftCustom = d.customRoleId?.trim();
      final String? customOut;
      if (draftCustom != null && draftCustom.isNotEmpty) {
        customOut = draftCustom;
      } else if (draftCustom == '' || existingCustom != null) {
        customOut = '';
      } else {
        customOut = null;
      }
      final existingGuardianName = (cur['guardianName'] as String?) ?? '';
      final existingGuardianPhone = (cur['guardianPhone'] as String?) ?? '';
      final guardianName = d.guardianName.trim().isEmpty ? existingGuardianName : d.guardianName;
      final guardianPhone = d.guardianPhone.trim().isEmpty ? existingGuardianPhone : d.guardianPhone;
      await _dio.put<void>('accounts/$id', data: {
        'fullName': d.fullName,
        'displayName': d.displayName,
        'phone': d.phone,
        'email': row['email'],
        'avatar': cur['avatar'],
        'birthDate': cur['birthDate'],
        'nationalId': cur['nationalId'],
        'whatsAppPhone': cur['whatsAppPhone'],
        'outsideArea': cur['outsideArea'],
        'registrationNotes': cur['registrationNotes'],
        'address': cur['address'],
        'serviceClass': cur['serviceClass'],
        'serviceClassYear': cur['serviceClassYear'],
        'guardianName': guardianName,
        'guardianPhone': guardianPhone,
        'confessionFather': cur['confessionFather'],
        'confessionChurch': cur['confessionChurch'],
        'isDeacon': cur['isDeacon'],
        'bio': cur['bio'],
        'fatherPhone': cur['fatherPhone'],
        'motherPhone': cur['motherPhone'],
        'customRoleId': ?customOut,
      });
      final resultingCustom = customOut == null ? existingCustom : (customOut.isEmpty ? null : customOut);
      if (d.password.isNotEmpty) await _dio.post<void>('accounts/$id/set-password', data: {'password': d.password});
      if ((row['active'] == true) != d.active) await _dio.put<void>('accounts/$id/status', data: {'active': d.active});
      return _user({...row, 'fullName': d.fullName, 'phone': d.phone, 'active': d.active, 'customRoleId': resultingCustom}, displayName: d.displayName);
    });
  }

  @override
  Future<Result<void>> setActive(AppUser actor, String id, bool active) => _run(() async {
        await _dio.put<void>('accounts/$id/status', data: {'active': active});
      });

  /// The new password is chosen by the caller; the account must change it at
  /// next login and is signed out everywhere.
  @override
  Future<Result<void>> resetPassword(AppUser actor, String id, String password) => _run<void>(() async {
        await _dio.post<void>('accounts/$id/set-password', data: {'password': password});
      });

  /// What the API does offer: a generated temporary password, shown once.
  Future<Result<String>> generateTemporaryPassword(String id) => _run(() async {
        final d = (await _dio.post<Map<String, dynamic>>('accounts/$id/reset-password')).data!;
        return '${d['temporaryPassword']}';
      });

  @override
  Future<Result<void>> delete(AppUser actor, String id) => _run<void>(() async {
        await _dio.delete<void>('accounts/$id');
      });
}
