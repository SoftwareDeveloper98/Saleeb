import 'package:dio/dio.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/settings/domain/about_info.dart';

/// "About" rows from `GET/PUT/DELETE api/v1/about` (admin writes). The
/// built-in rows (flavor, web base, sources) are static app metadata defined
/// in [defaultAboutEntries]; the server only stores edits to them and the
/// custom rows. Keys `branding.*` belong to the branding endpoint and are
/// ignored here.
class RemoteAboutInfoRepository implements AboutInfoRepository {
  RemoteAboutInfoRepository(this._dio);

  final Dio _dio;

  /// Built-in rows without the "demo data" notice, which describes the mock
  /// layer and is false once the app talks to a server.
  static final List<AboutEntry> _builtIns = [for (final e in defaultAboutEntries) if (e.id != 'mockNotice') e];

  Future<List<Map<String, dynamic>>> _fetch() async {
    final res = await _dio.get<List<dynamic>>('about');
    return [
      for (final e in res.data!.cast<Map>())
        if (!'${e['key']}'.startsWith('branding.')) e.cast<String, dynamic>(),
    ];
  }

  @override
  Future<List<AboutEntry>> entries() async {
    List<Map<String, dynamic>> rows;
    try {
      rows = await _fetch();
    } on Object {
      // The built-ins are local app info, not server data; custom rows are
      // simply not shown while the API is unreachable.
      return _builtIns;
    }
    final byKey = {for (final r in rows) '${r['key']}': r};
    AboutEntry fromRow(Map<String, dynamic> r) => AboutEntry(
      id: '${r['key']}',
      titleAr: '${r['titleAr'] ?? ''}',
      titleEn: '${r['titleEn'] ?? ''}',
      valueAr: '${r['valueAr'] ?? ''}',
      valueEn: '${r['valueEn'] ?? ''}',
    );
    final builtIn = {for (final d in _builtIns) d.id};
    return [
      for (final d in _builtIns)
        if (byKey[d.id] case final r?)
          d.copyWith(titleAr: '${r['titleAr'] ?? ''}', titleEn: '${r['titleEn'] ?? ''}', valueAr: '${r['valueAr'] ?? ''}', valueEn: '${r['valueEn'] ?? ''}')
        else
          d,
      for (final r in (rows..sort((a, b) => ((a['order'] as num?) ?? 0).compareTo((b['order'] as num?) ?? 0))))
        if (!builtIn.contains('${r['key']}')) fromRow(r),
    ];
  }

  @override
  Future<Result<void>> save(AppUser actor, List<AboutEntry> rows) async {
    final invalid = AboutRules.validate(rows);
    if (invalid != null) return Result.err(ValidationFailure(invalid));
    try {
      final existing = await _fetch();
      final keep = {for (final r in rows) r.id};
      for (final e in existing) {
        if (!keep.contains('${e['key']}')) await _dio.delete<void>('about/${e['id']}');
      }
      for (var i = 0; i < rows.length; i++) {
        final r = rows[i];
        final overridden = r.titleAr.isNotEmpty || r.titleEn.isNotEmpty || r.valueAr.isNotEmpty || r.valueEn.isNotEmpty;
        if (r.builtIn && !overridden) {
          final old = existing.where((e) => '${e['key']}' == r.id).firstOrNull;
          if (old != null) await _dio.delete<void>('about/${old['id']}');
          continue;
        }
        await _dio.put<Map<String, dynamic>>('about', data: {'key': r.id, 'titleAr': r.titleAr, 'titleEn': r.titleEn, 'valueAr': r.valueAr, 'valueEn': r.valueEn, 'order': i});
      }
      return const Result.ok(null);
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }

  @override
  Future<Result<void>> restoreDefaults(AppUser actor) async {
    try {
      for (final e in await _fetch()) {
        await _dio.delete<void>('about/${e['id']}');
      }
      return const Result.ok(null);
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }
}
