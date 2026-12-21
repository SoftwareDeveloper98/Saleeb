import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/hot_campaigns/domain/hot_campaign_models.dart';
import 'package:saleeb_app/features/hot_campaigns/domain/hot_campaign_repository.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_models.dart';

/// Hot Campaigns against `api/v1/hot-campaigns`. The server decides the phase,
/// the audience, the limits and the notifications (a background job there
/// replaces [dispatchDue]); spins go through the wheel endpoints as `hot:{id}`.
class RemoteHotCampaignRepository implements HotCampaignRepository {
  RemoteHotCampaignRepository(this._dio);

  final Dio _dio;
  final ValueNotifier<int> _changes = ValueNotifier(0);

  @override
  Listenable get changes => _changes;

  // The phase of every campaign comes from the server's clock; this is only
  // used by widgets to hide a countdown at the exact end.
  @override
  DateTime now() => DateTime.now().toUtc();

  Future<Result<T>> _run<T>(Future<T> Function() body) async {
    try {
      return Result.ok(await body());
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }

  static Map<String, dynamic> _m(Object? v) => Map<String, dynamic>.from(v as Map);

  static HotCampaignView? _view(Object? v) => v is Map ? HotCampaignView.fromJson(_m(v)) : null;

  static DateTime? _dt(Object? v) => v is String ? DateTime.tryParse(v)?.toUtc() : null;

  // ------------------------------------------------------------------ users

  @override
  Future<Result<HotFloating>> floatingFor(AppUser user) => _run(() async {
        final d = _m((await _dio.get<dynamic>('hot-campaigns/floating')).data);
        return HotFloating(active: _view(d['active']), teaser: _view(d['teaser']), lingering: _view(d['lingering']), nextChange: _dt(d['nextChange']));
      });

  @override
  Future<Result<HotCampaignView>> viewFor(AppUser user, String id) => _run(() async => HotCampaignView.fromJson(_m((await _dio.get<dynamic>('hot-campaigns/$id/view')).data)));

  @override
  Future<void> track(AppUser user, String campaignId, HotEvent event) async {
    try {
      await _dio.post<void>('hot-campaigns/$campaignId/track', data: {'event': event.name});
    } on Object {
      // analytics are best-effort: never block the UI on them
    }
  }

  // ------------------------------------------------------------- management

  @override
  Future<Result<List<HotCampaignView>>> list(AppUser actor, {String? familyId}) => _run(() async {
        final d = (await _dio.get<dynamic>('hot-campaigns', queryParameters: {'familyId': ?familyId})).data;
        return [for (final j in (d as List? ?? const [])) HotCampaignView.fromJson(_m(j))];
      });

  @override
  Future<Result<List<LuckyWheel>>> baseWheels(AppUser actor, String familyId) => _run(() async {
        final d = (await _dio.get<dynamic>('hot-campaigns/families/$familyId/base-wheels')).data;
        return [for (final j in (d as List? ?? const [])) LuckyWheel.fromJson(_m(j))];
      });

  @override
  Future<Result<HotCampaign>> save(AppUser actor, HotCampaign campaign) => _run(() async {
        final d = _m((await _dio.put<dynamic>('hot-campaigns/${campaign.id}', data: campaign.toJson())).data);
        _changes.value++;
        return HotCampaign.fromJson(d);
      });

  @override
  Future<Result<void>> setLifecycle(AppUser actor, String id, HotLifecycle lifecycle) => _run<void>(() async {
        await _dio.put<void>('hot-campaigns/$id/lifecycle', data: {'lifecycle': lifecycle.name});
        _changes.value++;
      });

  @override
  Future<Result<void>> setEnabled(AppUser actor, String id, bool enabled) => _run<void>(() async {
        await _dio.put<void>('hot-campaigns/$id/enabled', data: {'enabled': enabled});
        _changes.value++;
      });

  @override
  Future<Result<void>> delete(AppUser actor, String id) => _run<void>(() async {
        await _dio.delete<void>('hot-campaigns/$id');
        _changes.value++;
      });

  @override
  Future<Result<HotAnalytics>> analytics(AppUser actor, String id) => _run(() async {
        final d = _m((await _dio.get<dynamic>('hot-campaigns/$id/analytics')).data);
        int i(Object? v) => (v as num?)?.toInt() ?? 0;
        return HotAnalytics(
          impressions: i(d['impressions']),
          clicks: i(d['clicks']),
          visits: i(d['visits']),
          uniqueViewers: i(d['uniqueViewers']),
          spins: i(d['spins']),
          wins: i(d['wins']),
          uniqueSpinners: i(d['uniqueSpinners']),
          byPrize: {
            for (final e in _m(d['byPrize'] ?? const <String, dynamic>{}).entries) e.key: i(e.value),
          },
        );
      });

  /// Notifications are sent by the server's background job.
  @override
  Future<int> dispatchDue() async => 0;

  /// New campaigns get a client-made GUID (the server accepts the id on PUT).
  @override
  String newId() => newWheelId();
}
