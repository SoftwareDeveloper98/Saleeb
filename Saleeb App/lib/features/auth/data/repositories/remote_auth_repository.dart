import 'package:dio/dio.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/network/dio_client.dart';
import 'package:saleeb_app/core/network/token_store.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/auth/domain/entities/football_team_option.dart';
import 'package:saleeb_app/features/auth/domain/failures/auth_failures.dart';
import 'package:saleeb_app/features/auth/domain/repositories/auth_repository.dart';

/// Authentication against the ASP.NET Core API (`api/v1/auth/*`).
///
/// JWT access + rotating refresh token live in the [TokenStore]. Nothing here
/// falls back to local data: a failing call returns an [Err].
class RemoteAuthRepository implements AuthRepository {
  RemoteAuthRepository(this._dio, this._tokens, {this.deviceId});

  final Dio _dio;
  final TokenStore _tokens;
  final String? deviceId;

  // ------------------------------------------------------------ mapping
  static AppUser userFromJson(Map<String, dynamic> j) => AppUser(
    id: '${j['id']}',
    role: UserRole.fromId(j['role'] as String?),
    fullName: (j['fullName'] as String?) ?? '',
    displayName: (j['displayName'] as String?) ?? (j['fullName'] as String?) ?? '',
    phone: (j['phone'] as String?) ?? '',
    email: j['email'] as String?,
    accountId: j['accountId'] as String?,
    mustChangePassword: j['mustChangePassword'] == true,
    avatar: j['avatar'] as String?,
    gradeId: j['gradeId'] as String?,
    classId: j['classId'] as String?,
    familyId: j['familyId'] as String?,
    churchId: j['churchId'] as String?,
    classIds: ((j['classIds'] as List?) ?? const []).map((e) => '$e').toList(),
    nationalId: j['nationalId'] is String && (j['nationalId'] as String).trim().isNotEmpty
        ? (j['nationalId'] as String).trim()
        : null,
    qrPayload: j['qrPayload'] is String && (j['qrPayload'] as String).isNotEmpty
        ? j['qrPayload'] as String
        : null,
    qrIssuedAt: DateTime.tryParse('${j['qrIssuedAt'] ?? ''}')?.toUtc(),
    qrExpiresAt: DateTime.tryParse('${j['qrExpiresAt'] ?? ''}')?.toUtc(),
  );

  Future<AppUser> _storeSession(Map<String, dynamic> body) async {
    await _tokens.save(
      accessToken: body['accessToken'] as String,
      refreshToken: body['refreshToken'] as String?,
    );
    return userFromJson((body['user'] as Map).cast<String, dynamic>());
  }

  /// Maps a transport/API error to a domain failure.
  static Failure mapError(DioException e) {
    final api = ApiError.from(e);
    if (api == null) return DioClient.mapError(e);
    switch (api.code) {
      case 'invalid_credentials':
        return const InvalidCredentialsFailure();
      case 'locked':
        return const TooManyAttemptsFailure();
      case 'account_inactive':
        return const AccountDisabledFailure();
      case 'pending_approval':
        return const RegistrationPendingFailure();
      case 'registration_rejected':
        return const RegistrationRejectedFailure();
      case 'duplicate_phone':
        return const PhoneAlreadyRegisteredFailure();
      case 'duplicate_national_id':
        return const NationalIdAlreadyRegisteredFailure();
    }
    if (api.status == 429) return const TooManyAttemptsFailure();
    if (api.status == 400 || api.status == 422) {
      if (api.hasField('code')) return const InvalidResetCodeFailure();
      if (api.hasField('phone')) return const InvalidPhoneFailure();
      if (api.hasField('fullName')) return const InvalidNameFailure();
      if (api.hasField('gradeId')) return const MissingGradeFailure();
      if (api.hasField('egyptianFootballTeamId') || api.hasField('internationalFootballTeamId') || api.hasField('footballTeamId')) return const MissingFootballTeamFailure();
      if (api.hasField('password') || api.hasField('newPassword') || api.hasField('next')) {
        return api.hasField('next') && api.message.contains('differ')
            ? const SamePasswordFailure()
            : const WeakPasswordFailure();
      }
      if (api.hasField('current')) return const WrongCurrentPasswordFailure();
      if (api.hasField('confirm')) return const PasswordMismatchFailure();
      if (api.hasField('nationalId')) return const InvalidNationalIdFailure();
      return ValidationFailure(api.message);
    }
    return DioClient.mapError(e);
  }

  // ------------------------------------------------------------ contract
  @override
  Future<Result<AppUser?>> restoreSession() async {
    final hasTokens = (_tokens.refreshToken ?? _tokens.accessToken) != null;
    if (!hasTokens) return const Result.ok(null);
    try {
      // The interceptor refreshes an expired access token and retries once.
      final res = await _dio.get<Map<String, dynamic>>('auth/me');
      return Result.ok(userFromJson(res.data!));
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 401 || status == 403) {
        await _tokens.clear();
        return const Result.ok(null);
      }
      // Offline / server down: keep the tokens, report the failure.
      return Result.err(DioClient.mapError(e));
    } on Object catch (e) {
      return Result.err(UnexpectedFailure(e));
    }
  }

  @override
  Future<Result<AppUser>> logIn({
    required String identifier,
    required String password,
  }) async {
    if (identifier.trim().isEmpty || password.isEmpty) {
      return const Result.err(EmptyCredentialsFailure());
    }
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        'auth/login',
        data: {
          'nationalId': identifier.trim(),
          'password': password,
          if (deviceId != null) 'deviceId': deviceId,
        },
      );
      return Result.ok(await _storeSession(res.data!));
    } on DioException catch (e) {
      return Result.err(mapError(e));
    } on Object catch (e) {
      return Result.err(UnexpectedFailure(e));
    }
  }

  @override
  Future<Result<void>> changePassword({
    required String userId,
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        'auth/change-password',
        data: {
          'current': currentPassword,
          'next': newPassword,
          'confirm': newPassword,
        },
      );
      // The server revokes the other sessions and returns a fresh token pair.
      await _storeSession(res.data!);
      return const Result.ok(null);
    } on DioException catch (e) {
      return Result.err(mapError(e));
    } on Object catch (e) {
      return Result.err(UnexpectedFailure(e));
    }
  }

  @override
  Future<Result<RegistrationReceipt>> register({
    required String fullName,
    required String phone,
    required String password,
    required String gradeId,
    required String groupId,
    required String egyptianFootballTeamId,
    required String internationalFootballTeamId,
    required String nationalId,
    required String fatherPhone,
    required String motherPhone,
    required String confessionFather,
    required String confessionChurch,
    required bool isDeacon,
    required bool outsideArea,
    String? whatsAppPhone,
    String? registrationNotes,
  }) async {
    if (gradeId.isEmpty) return const Result.err(MissingGradeFailure());
    if (groupId.isEmpty) return const Result.err(MissingGroupFailure());
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        'auth/register',
        data: {
          'fullName': fullName.trim(),
          'phone': phone.trim(),
          'password': password,
          'gradeId': gradeId,
          'groupId': groupId,
          'egyptianFootballTeamId': egyptianFootballTeamId,
          'internationalFootballTeamId': internationalFootballTeamId,
          'nationalId': nationalId.trim(),
          'fatherPhone': fatherPhone.trim(),
          'motherPhone': motherPhone.trim(),
          'confessionFather': confessionFather.trim(),
          'confessionChurch': confessionChurch.trim(),
          'isDeacon': isDeacon,
          'outsideArea': outsideArea,
          if (whatsAppPhone?.trim().isNotEmpty == true) 'whatsAppPhone': whatsAppPhone!.trim(),
          if (registrationNotes?.trim().isNotEmpty == true) 'registrationNotes': registrationNotes!.trim(),
        },
      );
      final body = res.data!;
      return Result.ok(RegistrationReceipt(
        id: '${body['id']}',
        fullName: '${body['fullName']}',
        nationalId: '${body['nationalId']}',
        status: '${body['status'] ?? 'pending'}',
      ));
    } on DioException catch (e) {
      return Result.err(mapError(e));
    } on Object catch (e) {
      return Result.err(UnexpectedFailure(e));
    }
  }

  @override
  Future<Result<void>> logOut() async {
    final refresh = _tokens.refreshToken;
    try {
      if (refresh != null) {
        await _dio.post<void>('auth/logout', data: {'refreshToken': refresh});
      }
    } on DioException {
      // Best effort: the local session ends either way.
    } finally {
      await _tokens.clear();
    }
    return const Result.ok(null);
  }

  @override
  Future<Result<List<GradeOption>>> getGrades() async {
    try {
      final res = await _dio.get<List<dynamic>>('auth/grades');
      return Result.ok([
        for (final raw in res.data ?? const [])
          if (raw case final Map g)
            GradeOption(
              id: '${g['id']}',
              name: '${g['name']}',
              nameEn: g['nameEn'] as String?,
            ),
      ]);
    } on DioException catch (e) {
      return Result.err(mapError(e));
    } on Object catch (e) {
      return Result.err(UnexpectedFailure(e));
    }
  }

  @override
  Future<Result<List<RegistrationGroup>>> getGroups(String gradeId) async {
    try {
      final res = await _dio.get<List<dynamic>>('auth/grades/$gradeId/groups');
      return Result.ok([
        for (final raw in res.data ?? const [])
          RegistrationGroup(id: '${(raw as Map)['id']}', name: '${raw['name']}', nameEn: raw['nameEn'] as String?),
      ]);
    } on DioException catch (e) {
      return Result.err(mapError(e));
    } on Object catch (e) {
      return Result.err(UnexpectedFailure(e));
    }
  }

  @override
  Future<Result<List<FootballTeamOption>>> getFootballTeams(String category) async {
    try {
      final res = await _dio.get<List<dynamic>>('auth/teams', queryParameters: {'category': category});
      final teams = [
        for (final raw in res.data ?? const [])
          FootballTeamOption(
            id: '${(raw as Map)['id']}',
            name: '${raw['name']}',
            country: '${raw['country']}',
            kind: '${raw['kind']}',
            nameAr: '${raw['nameAr'] ?? raw['name']}',
            countryAr: '${raw['countryAr'] ?? raw['country']}',
            logoUrl: '${raw['logoUrl'] ?? ''}',
          ),
      ];
      return Result.ok(teams.where((team) => team.kind == 'club').toList());
    } on DioException catch (e) {
      return Result.err(mapError(e));
    } on Object catch (e) {
      return Result.err(UnexpectedFailure(e));
    }
  }

  @override
  Future<Result<AppUser>> refreshUser(String userId) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('auth/me');
      return Result.ok(userFromJson(res.data!));
    } on DioException catch (e) {
      return Result.err(mapError(e));
    } on Object catch (e) {
      return Result.err(UnexpectedFailure(e));
    }
  }

  /// Issues a 6-digit recovery code. The server answers the same way whether
  /// or not the account exists; the code is returned only in demo flavors.
  @override
  Future<Result<String?>> requestPasswordReset(String identifier) async {
    final id = identifier.trim();
    if (id.isEmpty) return const Result.err(EmptyCredentialsFailure());
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        'auth/password-reset/request',
        data: {'identifier': id},
      );
      return Result.ok(res.data?['code'] as String?);
    } on DioException catch (e) {
      return Result.err(mapError(e));
    } on Object catch (e) {
      return Result.err(UnexpectedFailure(e));
    }
  }

  @override
  Future<Result<void>> resetPassword({
    required String identifier,
    required String code,
    required String newPassword,
  }) async {
    try {
      await _dio.post<void>(
        'auth/password-reset/confirm',
        data: {
          'identifier': identifier.trim(),
          'code': code.trim(),
          'newPassword': newPassword,
        },
      );
      return const Result.ok(null);
    } on DioException catch (e) {
      return Result.err(mapError(e));
    } on Object catch (e) {
      return Result.err(UnexpectedFailure(e));
    }
  }
}
