import 'package:dio/dio.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/family_content/domain/content_core.dart';
import 'package:saleeb_app/features/internal_onboarding/domain/tour_models.dart';
import 'package:saleeb_app/features/internal_onboarding/domain/tour_repository.dart';

/// The In-App Introduction against `api/v1/content/tours`. Which campaign a
/// user sees (audience, dates, frequency, revision, season) and the review
/// workflow are decided by the server. The only client-side state is the set
/// of `everyLogin` campaigns already shown during this app run, which is sent
/// along so the server does not offer them again in the same session.
class RemoteTourRepository implements InternalOnboardingRepository {
  RemoteTourRepository(this._dio);

  final Dio _dio;
  static const _base = 'content/tours';
  final Set<String> _session = {};

  Future<Result<T>> _run<T>(Future<T> Function() body) async {
    try {
      return Result.ok(await body());
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }

  static Map<String, dynamic> _m(Object? v) => Map<String, dynamic>.from(v as Map);

  static TourPlan? _plan(Object? v) {
    final p = _m(v)['plan'];
    if (p == null) return null;
    final j = _m(p);
    final c = TourCampaign.fromJson(j['campaign']);
    if (c == null) return null;
    return TourPlan(campaign: c, slides: [for (final s in (j['slides'] as List? ?? const [])) ?TourSlide.fromJson(s)], seasonId: j['seasonId'] as String?);
  }

  Future<Result<void>> _post(String path, [Object? data]) => _run<void>(() async {
        await _dio.post<void>('$_base/$path', data: data);
      });

  @override
  Future<Result<TourConfig>> published(AppUser viewer, {String? familyId}) =>
      _run(() async => TourConfig.fromJson((await _dio.get<dynamic>('$_base/published', queryParameters: {'familyId': ?familyId})).data));

  @override
  Future<Result<TourDraft>> draft(AppUser actor, String familyId) => _run(() async {
        final j = _m((await _dio.get<dynamic>('$_base/families/$familyId/draft')).data);
        return TourDraft(config: TourConfig.fromJson(j['config']), hasChanges: j['hasChanges'] == true);
      });

  @override
  Future<Result<void>> saveDraft(AppUser actor, String familyId, TourConfig config) => _run<void>(() async {
        await _dio.put<void>('$_base/families/$familyId/draft', data: config.toJson());
      });

  @override
  Future<Result<WorkflowState>> workflow(AppUser actor, String familyId) => _run(() async => WorkflowState.fromJson((await _dio.get<dynamic>('$_base/families/$familyId/workflow')).data));

  @override
  Future<Result<void>> submit(AppUser actor, String familyId) => _post('families/$familyId/submit');

  @override
  Future<Result<void>> review(AppUser actor, String familyId, ReviewDecision decision, {String comment = ''}) =>
      _post('families/$familyId/review', {'decision': decision.name, 'comment': comment});

  @override
  Future<Result<void>> publish(AppUser actor, String familyId, {DateTime? at, Set<String> reshow = const {}}) =>
      _post('families/$familyId/publish', {'at': at?.toUtc().toIso8601String(), 'reshow': reshow.toList()});

  @override
  Future<Result<DateTime?>> scheduledAt(AppUser actor, String familyId) =>
      _run(() async => CairoTime.parse(_m((await _dio.get<dynamic>('$_base/families/$familyId/schedule')).data)['at']));

  @override
  Future<Result<void>> cancelSchedule(AppUser actor, String familyId) => _run<void>(() async {
        await _dio.delete<void>('$_base/families/$familyId/schedule');
      });

  @override
  Future<Result<void>> unpublish(AppUser actor, String familyId) => _post('families/$familyId/unpublish');

  @override
  Future<Result<void>> discardDraft(AppUser actor, String familyId) => _run<void>(() async {
        await _dio.delete<void>('$_base/families/$familyId/draft');
      });

  @override
  Future<Result<void>> resetToDefault(AppUser actor, String familyId) => _post('families/$familyId/reset');

  @override
  Future<Result<void>> copyToFamily(AppUser actor, {required String from, required String to}) => _post('families/$to/copy-from/$from');

  @override
  Future<Result<Map<String, TourStats>>> stats(AppUser actor, String familyId) => _run(() async {
        final j = _m((await _dio.get<dynamic>('$_base/families/$familyId/stats')).data);
        return {
          for (final e in j.entries)
            e.key: TourStats(shown: (e.value['shown'] as num?)?.toInt() ?? 0, completed: (e.value['completed'] as num?)?.toInt() ?? 0, skipped: (e.value['skipped'] as num?)?.toInt() ?? 0),
        };
      });

  @override
  Future<Result<TourFamilyStats>> familyStats(AppUser actor, String familyId) => _run(() async {
        final j = _m((await _dio.get<dynamic>('$_base/families/$familyId/summary')).data);
        return TourFamilyStats(
          activePages: (j['activePages'] as num).toInt(),
          activeCampaigns: (j['activeCampaigns'] as num).toInt(),
          totalCampaigns: (j['totalCampaigns'] as num).toInt(),
          status: ContentStatus.parse(j['status']),
          scheduledAt: CairoTime.parse(j['scheduledAt']),
        );
      });

  @override
  Future<Result<List<TourGroupOption>>> targetableGroups(AppUser actor, String familyId) => _run(() async => [
        for (final g in (await _dio.get<dynamic>('$_base/families/$familyId/groups')).data as List) TourGroupOption(id: '${g['id']}', name: '${g['name']}'),
      ]);

  @override
  Future<Result<TourPlan?>> pending(AppUser user, {String? route, String? seasonId}) => _run(() async => _plan((await _dio.get<dynamic>('$_base/pending', queryParameters: {
        'route': ?route,
        'seasonId': ?seasonId,
        if (_session.isNotEmpty) 'exclude': _session.join(','),
      })).data));

  Future<Result<void>> _mark(String id, String what) => _run<void>(() async {
        await _dio.post<void>('$_base/campaigns/$id/$what');
      });

  @override
  Future<Result<void>> markShown(AppUser user, String campaignId) async {
    final r = await _mark(campaignId, 'shown');
    if (r.isOk) _session.add(campaignId);
    return r;
  }

  @override
  Future<Result<void>> markCompleted(AppUser user, String campaignId) => _mark(campaignId, 'completed');

  @override
  Future<Result<void>> markSkipped(AppUser user, String campaignId) => _mark(campaignId, 'skipped');

  @override
  Future<Result<List<TourCampaign>>> replayable(AppUser user) =>
      _run(() async => [for (final j in (await _dio.get<dynamic>('$_base/replayable')).data as List) ?TourCampaign.fromJson(j)]);

  @override
  Future<Result<TourPlan?>> planFor(AppUser user, String campaignId, {String? seasonId, String? familyId}) =>
      _run(() async => _plan((await _dio.get<dynamic>('$_base/plan/$campaignId', queryParameters: {'seasonId': ?seasonId, 'familyId': ?familyId})).data));
}
