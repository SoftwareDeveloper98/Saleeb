import 'package:dio/dio.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/family_content/domain/content_core.dart';
import 'package:saleeb_app/features/family_content/domain/daily_verse.dart';

/// Daily verses against `api/v1/content/verses`. Ownership, the approval
/// workflow, overlap checks and "which verse is live now" are decided by the
/// server; this class only maps JSON.
class RemoteDailyVerseRepository implements DailyVerseRepository {
  RemoteDailyVerseRepository(this._dio);

  final Dio _dio;

  static const _base = 'content/verses';

  Future<Result<T>> _run<T>(Future<T> Function() body) async {
    try {
      return Result.ok(await body());
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }

  static Map<String, dynamic> _m(Object? v) => Map<String, dynamic>.from(v as Map);

  static DailyVerse _verse(Object? j) => DailyVerse.fromJson(j) ?? (throw const FormatException('verse'));

  Future<DailyVerse> _post(String path, [Object? data]) async => _verse((await _dio.post<dynamic>('$_base/$path', data: data)).data);

  VerseResolution _resolution(Object? d) {
    final j = _m(d);
    return VerseResolution(
      verse: j['verse'] == null ? null : _verse(j['verse']),
      source: switch ('${j['source']}') {
        'active' => VerseSource.active,
        'fallbackLast' => VerseSource.fallbackLast,
        _ => VerseSource.none,
      },
      expiresAt: CairoTime.parse(j['expiresAt']),
      next: j['next'] == null ? null : _verse(j['next']),
    );
  }

  @override
  Future<Result<List<DailyVerse>>> list(AppUser actor, String familyId) =>
      _run(() async => [for (final j in (await _dio.get<dynamic>('$_base/families/$familyId')).data as List) _verse(j)]);

  @override
  Future<Result<DailyVerse>> save(AppUser actor, DailyVerse verse) => _run(() async {
        final body = verse.toJson()..remove('id');
        if (verse.id.isEmpty) return _verse((await _dio.post<dynamic>(_base, data: body)).data);
        return _verse((await _dio.put<dynamic>('$_base/${verse.id}', data: body)).data);
      });

  @override
  Future<Result<void>> delete(AppUser actor, String id) => _run<void>(() async {
        await _dio.delete<void>('$_base/$id');
      });

  @override
  Future<Result<DailyVerse>> submit(AppUser actor, String id) => _run(() => _post('$id/submit'));

  @override
  Future<Result<DailyVerse>> review(AppUser actor, String id, ReviewDecision decision, {String comment = ''}) =>
      _run(() => _post('$id/review', {'decision': decision.name, 'comment': comment}));

  @override
  Future<Result<DailyVerse>> publish(AppUser actor, String id) => _run(() => _post('$id/publish'));

  @override
  Future<Result<DailyVerse>> unpublish(AppUser actor, String id) => _run(() => _post('$id/unpublish'));

  @override
  Future<Result<DailyVerse>> archive(AppUser actor, String id) => _run(() => _post('$id/archive'));

  @override
  Future<Result<DailyVerse>> restore(AppUser actor, String id) => _run(() => _post('$id/restore'));

  @override
  Future<Result<void>> reorderUpcoming(AppUser actor, String familyId, List<String> orderedIds) => _run<void>(() async {
        await _dio.put<void>('$_base/families/$familyId/order', data: {'ids': orderedIds});
      });

  @override
  Future<Result<DailyVerse>> copyToFamily(AppUser actor, String id, String toFamilyId) => _run(() => _post('$id/copy', {'toFamilyId': toFamilyId}));

  @override
  Future<Result<VerseResolution>> current(AppUser viewer, {String? familyId}) =>
      _run(() async => _resolution((await _dio.get<dynamic>('$_base/current', queryParameters: {'familyId': ?familyId})).data));

  @override
  Future<Result<VerseResolution>> currentForStudent(String studentId) => _run(() async => _resolution((await _dio.get<dynamic>('$_base/students/$studentId/current')).data));

  @override
  Future<Result<DateTime>> nextFreeStart(AppUser actor, String familyId) =>
      _run(() async => CairoTime.parse(_m((await _dio.get<dynamic>('$_base/families/$familyId/next-free-start')).data)['at']) ?? (throw const FormatException('at')));

  @override
  Future<Result<VerseFallback>> fallbackOf(AppUser actor, String familyId) =>
      _run(() async => VerseFallback.parse(_m((await _dio.get<dynamic>('$_base/families/$familyId/fallback')).data)['value']));

  @override
  Future<Result<void>> setFallback(AppUser actor, String familyId, VerseFallback f) => _run<void>(() async {
        await _dio.put<void>('$_base/families/$familyId/fallback', data: {'value': f.name});
      });
}
