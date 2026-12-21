import 'package:dio/dio.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/family_content/domain/content_core.dart';
import 'package:saleeb_app/features/home_config/domain/home_config.dart';
import 'package:saleeb_app/features/home_config/domain/home_config_repository.dart';

/// The family home layout against `api/v1/families/{familyId}/home/*`: draft, approval
/// workflow (submit/review), publish now or scheduled, unpublish, reset to the shipped
/// default, copy between families, history with previews and the featured-item picker.
/// The layout is stored by the server as the same `sections` JSON the app serialises.
/// When nothing is published the result is an empty layout, not a made-up one.
class RemoteHomeConfigRepository implements HomeConfigRepository {
  RemoteHomeConfigRepository(this._dio);

  final Dio _dio;

  String _fam(AppUser u, String? familyId) => (u.role == UserRole.admin ? familyId : null) ?? u.familyId ?? familyId ?? '';

  Future<Result<T>> _run<T>(Future<T> Function() body) async {
    try {
      return Result.ok(await body());
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }

  static HomeConfig _cfg(Object? sections) => HomeConfig.fromJson({'sections': sections ?? const []});

  @override
  Future<Result<HomeConfig>> published(AppUser viewer, {String? familyId}) => _run(() async {
        final d = (await _dio.get<Map<String, dynamic>>('families/${_fam(viewer, familyId)}/home/me')).data!;
        return _cfg(d['sections']);
      });

  @override
  Future<Result<HomeDraft>> draft(AppUser actor, String familyId) => _run(() async {
        final f = _fam(actor, familyId);
        final d = (await _dio.get<Map<String, dynamic>>('families/$f/home/draft')).data!;
        final pub = (await _dio.get<Map<String, dynamic>>('families/$f/home/me')).data!;
        final c = _cfg(d['sections']);
        return HomeDraft(config: c, hasChanges: c != _cfg(pub['sections']));
      });

  @override
  Future<Result<void>> saveDraft(AppUser actor, String familyId, HomeConfig config) => _run(() async {
        await _dio.put<void>('families/${_fam(actor, familyId)}/home/draft', data: {'sections': config.toJson()['sections']});
      });

  String _base(AppUser u, String familyId) => 'families/${_fam(u, familyId)}/home';

  static DateTime? _dt(Object? v) => v == null ? null : DateTime.tryParse('$v')?.toUtc();

  @override
  Future<Result<WorkflowState>> workflow(AppUser actor, String familyId) => _run(() async {
        final d = (await _dio.get<Map<String, dynamic>>('${_base(actor, familyId)}/workflow')).data!;
        return WorkflowState(
          status: ContentStatus.parse(d['status']),
          step: (d['step'] as num?)?.toInt() ?? 0,
          submittedBy: d['submittedBy'] as String?,
          notes: [
            for (final n in (d['notes'] as List? ?? const []))
              ReviewNote(byId: '${(n as Map)['byId']}', at: _dt(n['at']) ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true), decision: '${n['decision']}', text: '${n['text'] ?? ''}'),
          ],
        );
      });

  @override
  Future<Result<void>> submit(AppUser actor, String familyId) => _run(() async {
        await _dio.post<void>('${_base(actor, familyId)}/submit');
      });

  @override
  Future<Result<void>> review(AppUser actor, String familyId, ReviewDecision decision, {String comment = ''}) => _run(() async {
        await _dio.post<void>('${_base(actor, familyId)}/review', data: {'decision': decision.name, if (comment.isNotEmpty) 'comment': comment});
      });

  @override
  Future<Result<void>> publish(AppUser actor, String familyId, {DateTime? at}) => _run(() async {
        if (at != null && at.isAfter(DateTime.now())) {
          await _dio.post<void>('${_base(actor, familyId)}/schedule', data: {'at': at.toUtc().toIso8601String()});
        } else {
          await _dio.post<void>('${_base(actor, familyId)}/publish');
        }
      });

  @override
  Future<Result<DateTime?>> scheduledAt(AppUser actor, String familyId) => _run(() async {
        final d = (await _dio.get<Map<String, dynamic>>('${_base(actor, familyId)}/workflow')).data!;
        return _dt(d['scheduledAt']);
      });

  @override
  Future<Result<void>> cancelSchedule(AppUser actor, String familyId) => _run(() async {
        await _dio.delete<void>('${_base(actor, familyId)}/schedule');
      });

  @override
  Future<Result<void>> unpublish(AppUser actor, String familyId) => _run(() async {
        await _dio.post<void>('${_base(actor, familyId)}/unpublish');
      });

  @override
  Future<Result<void>> discardDraft(AppUser actor, String familyId) => _run(() async {
        final f = _fam(actor, familyId);
        final pub = (await _dio.get<Map<String, dynamic>>('families/$f/home/me')).data!;
        await _dio.put<void>('families/$f/home/draft', data: {'sections': pub['sections'] ?? const []});
      });

  @override
  Future<Result<void>> resetToDefault(AppUser actor, String familyId) => _run(() async {
        await _dio.post<void>('${_base(actor, familyId)}/reset');
      });

  @override
  Future<Result<void>> copyToFamily(AppUser actor, {required String from, required String to}) => _run(() async {
        await _dio.post<void>('families/$to/home/copy-from/$from');
      });

  @override
  Future<Result<List<HomePublication>>> history(AppUser actor, String familyId) => _run(() async {
        final base = _base(actor, familyId);
        final rows = (await _dio.get<Map<String, dynamic>>('$base/history', queryParameters: {'pageSize': 10})).data!['items'] as List;
        final out = <HomePublication>[];
        for (final r in rows) {
          final id = '${(r as Map)['id']}';
          final d = (await _dio.get<Map<String, dynamic>>('$base/history/$id')).data!;
          out.add(HomePublication(id: id, at: _dt(d['publishedAt']) ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true), byId: '${d['publishedBy']}', config: _cfg(d['sections'])));
        }
        return out;
      });

  @override
  Future<Result<void>> restoreToDraft(AppUser actor, String familyId, String publicationId) => _run(() async {
        await _dio.post<void>('families/${_fam(actor, familyId)}/home/history/$publicationId/restore');
      });

  @override
  Future<Result<HomeStats>> stats(AppUser actor, String familyId) => _run(() async {
        final f = _fam(actor, familyId);
        final pub = _cfg(((await _dio.get<Map<String, dynamic>>('families/$f/home/me')).data!)['sections']);
        final d = (await _dio.get<Map<String, dynamic>>('families/$f/home/draft')).data!;
        return HomeStats(activeSections: pub.sections.where((s) => s.enabled).length, totalSections: pub.sections.length, status: ContentStatus.parse(d['status']));
      });

  @override
  Future<Result<List<HomeRefOption>>> options(AppUser actor, FeaturedSource source) => _run(() async {
        final rows = (await _dio.get<List<dynamic>>('home/options', queryParameters: {'source': source.name})).data!;
        return [for (final r in rows) HomeRefOption(id: '${(r as Map)['id']}', label: '${r['label']}', subtitle: '${r['subtitle'] ?? ''}')];
      });

  /// Resolved from live data on the server (so renamed things stay current); `null` when it is gone or not visible.
  @override
  Future<Result<HomeResolved?>> resolve(FeaturedSource source, String refId) => _run(() async {
        final r = await _dio.get<Map<String, dynamic>>('home/resolve', queryParameters: {'source': source.name, 'refId': refId});
        final d = r.data;
        if (r.statusCode == 204 || d == null || d.isEmpty) return null;
        return HomeResolved(title: '${d['title']}', subtitle: '${d['subtitle'] ?? ''}', image: d['image'] as String?, route: d['route'] as String?);
      });
}
