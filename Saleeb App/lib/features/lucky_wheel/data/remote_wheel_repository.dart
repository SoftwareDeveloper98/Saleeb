import 'package:dio/dio.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/family_content/domain/content_core.dart' show CairoTime;
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_redemption.dart' show PrizeRedemption, WheelAuditEntry;
import 'package:saleeb_app/features/lucky_wheel/domain/family_wheel_core.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_engine.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_models.dart';
import 'package:saleeb_app/features/lucky_wheel/domain/wheel_repository.dart';

/// The lucky wheel against `api/v1/wheel/*`. Eligibility, the draw, stock,
/// daily limits, points and hand-overs are decided by the server; this class
/// only maps JSON. A Hot Campaign is played as wheel id `hot:{campaignId}`.
class RemoteWheelRepository implements WheelRepository {
  RemoteWheelRepository(this._dio);

  final Dio _dio;

  Future<Result<T>> _run<T>(Future<T> Function() body) async {
    try {
      return Result.ok(await body());
    } on Object catch (e) {
      return Result.err(apiFailure(e));
    }
  }

  static Map<String, dynamic> _m(Object? v) => Map<String, dynamic>.from(v as Map);
  static List<Map<String, dynamic>> _l(Object? v) => [for (final e in (v as List? ?? const [])) _m(e)];

  Future<T> _get<T>(String path, T Function(dynamic) map, {Map<String, dynamic>? query}) async => map((await _dio.get<dynamic>(path, queryParameters: query)).data);

  // ---------------------------------------------------------------- settings

  @override
  Future<Result<WheelSettings>> settings() => _run(() => _get('wheel/settings', (d) => WheelSettings.fromJson(_m(d))));

  @override
  Future<Result<void>> saveSettings(AppUser actor, WheelSettings settings) => _run<void>(() async {
        await _dio.put<void>('wheel/settings', data: settings.toJson());
      });

  // ----------------------------------------------------------------- listing

  @override
  Future<Result<List<LuckyWheel>>> allWheels(AppUser actor) => _run(() => _get('wheel/wheels', (d) => [for (final j in _l(d)) LuckyWheel.fromJson(j)]));

  @override
  Future<Result<List<LuckyWheel>>> liveWheels(AppUser user) => _run(() => _get('wheel/live', (d) => [for (final j in _l(d)) LuckyWheel.fromJson(j)]));

  @override
  Future<Result<List<LuckyWheel>>> familyWheels(AppUser actor, String familyId) =>
      _run(() => _get('wheel/families/$familyId/wheels', (d) => [for (final j in _l(d)) LuckyWheel.fromJson(j)]));

  // ------------------------------------------------------------------ status

  static DateTime? _at(Object? v) => CairoTime.parse(v);

  static WheelStatus _status(Map<String, dynamic> j) {
    final wheel = LuckyWheel.fromJson(_m(j['wheel']));
    final e = _m(j['eligibility']);
    final eligibility = e['ok'] == true
        ? Eligibility.ok(remaining: (e['remaining'] as num?)?.toInt())
        : Eligibility.no('${e['reasonKey']}', args: Map<String, Object?>.from((e['args'] as Map?) ?? const {}), nextAt: _at(e['nextAt']));
    final r = _m(j['report']);
    final report = WeightReport(
      total: (r['total'] as num?)?.toDouble() ?? 0,
      percent: {for (final p in ((r['percent'] as Map?) ?? const {}).entries) '${p.key}': (p.value as num).toDouble()},
      errors: [for (final x in (r['errors'] as List? ?? const [])) '$x'],
      warnings: [for (final x in (r['warnings'] as List? ?? const [])) '$x'],
    );
    final a = j['allowance'] == null ? null : _m(j['allowance']);
    return WheelStatus(
      wheel: wheel,
      eligibility: eligibility,
      history: [for (final s in _l(j['history'])) WheelSpin.fromJson(s)],
      report: report,
      config: j['config'] == null ? null : FamilyWheelConfig.fromJson(_m(j['config'])),
      allowance: a == null
          ? null
          : SpinAllowance(
              freeTotal: (a['freeTotal'] as num).toInt(),
              freeLeft: (a['freeLeft'] as num).toInt(),
              extraLeft: (a['extraLeft'] as num).toInt(),
              nextFreeAt: _at(a['nextFreeAt']),
              extraBoughtInWindow: (a['extraBoughtInWindow'] as num?)?.toInt() ?? 0,
            ),
      extraCost: (j['extraCost'] as num?)?.toInt() ?? 0,
      balance: (j['balance'] as num?)?.toInt() ?? 0,
      buyBlock: j['buyBlock'] as String?,
    );
  }

  @override
  Future<Result<WheelStatus>> status(AppUser user, String wheelId) => _run(() => _get('wheel/wheels/$wheelId/status', (d) => _status(_m(d))));

  @override
  Future<Result<LuckyWheel>> hotWheel(AppUser user, String campaignId) => _run(() => _get('wheel/wheels/hot:$campaignId/status', (d) => _status(_m(d)).wheel));

  // -------------------------------------------------------------------- spin

  @override
  Future<Result<SpinOutcome>> spin(AppUser user, String wheelId, String key) => _run(() async {
        final d = _m((await _dio.post<dynamic>('wheel/wheels/$wheelId/spin', data: {'key': key})).data);
        return SpinOutcome(
          spin: WheelSpin.fromJson(_m(d['spin'])),
          prize: WheelPrize.fromJson(_m(d['prize'])),
          segmentIndex: (d['segmentIndex'] as num).toInt(),
          remaining: (d['remaining'] as num?)?.toInt(),
          fallback: d['fallback'] == true,
        );
      });

  @override
  Future<Result<ExtraSpin>> buyExtraSpin(AppUser user, String wheelId, String key) =>
      _run(() async => ExtraSpin.fromJson(_m((await _dio.post<dynamic>('wheel/wheels/$wheelId/extra-spins', data: {'key': key})).data)));

  @override
  Future<Result<void>> collect(AppUser user, String spinId) => _run<void>(() async {
        await _dio.post<void>('wheel/spins/$spinId/collect');
      });

  // ------------------------------------------------------------- wheel edits

  @override
  Future<Result<void>> saveWheel(AppUser actor, LuckyWheel wheel) => _run<void>(() async {
        await _dio.put<void>('wheel/wheels/${wheel.id}', data: wheel.toJson());
      });

  @override
  Future<Result<void>> archiveWheel(AppUser actor, String id, {bool archived = true}) => _run<void>(() async {
        await _dio.post<void>('wheel/wheels/$id/archive', data: {'archived': archived});
      });

  @override
  Future<Result<void>> deleteWheel(AppUser actor, String id) => _run<void>(() async {
        await _dio.delete<void>('wheel/wheels/$id');
      });

  // ----------------------------------------------------------------- history

  static String _day(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Future<Result<List<WheelSpin>>> history(AppUser actor, SpinFilter f) => _run(() => _get(
        'wheel/history',
        (d) => [for (final j in _l(d)) WheelSpin.fromJson(j)],
        query: {
          if (f.from != null) 'from': _day(f.from!),
          if (f.to != null) 'to': _day(f.to!),
          if (f.prizeId != null) 'prizeId': f.prizeId,
          if (f.userId != null) 'userId': f.userId,
          if (f.gradeId != null) 'gradeId': f.gradeId,
          if (f.familyId != null) 'familyId': f.familyId,
          if (f.wheelId != null) 'wheelId': f.wheelId,
        },
      ));

  @override
  Future<Result<List<MySpin>>> myHistory(AppUser user) => _run(() => _get(
        'wheel/me/history',
        (d) => [
          for (final j in _l(d))
            MySpin(
              spin: WheelSpin.fromJson(_m(j['spin'])),
              wheelNameAr: '${j['wheelNameAr']}',
              wheelNameEn: '${j['wheelNameEn']}',
              campaignNameAr: j['campaignNameAr'] as String?,
              campaignNameEn: j['campaignNameEn'] as String?,
              redemption: j['redemption'] == null ? null : PrizeRedemption.fromJson(_m(j['redemption'])),
            ),
        ],
      ));

  // ----------------------------------------------------------- family scope

  @override
  Future<Result<FamilyWheelConfig>> familyConfig(AppUser actor, String familyId) =>
      _run(() => _get('wheel/families/$familyId/config', (d) => FamilyWheelConfig.fromJson(_m(d))));

  @override
  Future<Result<void>> saveFamilyConfig(AppUser actor, FamilyWheelConfig config) => _run<void>(() async {
        await _dio.put<void>('wheel/families/${config.familyId}/config', data: config.toJson());
      });

  @override
  Future<Result<List<PrizeRedemption>>> redemptions(AppUser actor, String familyId) =>
      _run(() => _get('wheel/families/$familyId/redemptions', (d) => [for (final j in _l(d)) PrizeRedemption.fromJson(j)]));

  @override
  Future<Result<void>> setRedemption(AppUser actor, String id, RedemptionStatus status, {String note = ''}) => _run<void>(() async {
        await _dio.put<void>('wheel/redemptions/$id/status', data: {'status': status.name, 'note': note});
      });

  @override
  Future<Result<FamilyWheelStats>> familyStats(AppUser actor, String familyId) => _run(() => _get('wheel/families/$familyId/stats', (d) {
        final j = _m(d);
        Map<String, int> ints(Object? v) => {for (final e in ((v as Map?) ?? const {}).entries) '${e.key}': (e.value as num).toInt()};
        return FamilyWheelStats(
          familyId: familyId,
          totalSpins: (j['totalSpins'] as num).toInt(),
          uniqueParticipants: (j['uniqueParticipants'] as num).toInt(),
          freeSpins: (j['freeSpins'] as num).toInt(),
          pointsSpins: (j['pointsSpins'] as num).toInt(),
          pointsSpent: (j['pointsSpent'] as num).toInt(),
          byPrize: ints(j['byPrize']),
          byCampaign: ints(j['byCampaign']),
          redemptions: {
            for (final e in ints(j['redemptions']).entries)
              ?RedemptionStatus.values.where((s) => s.name == e.key).firstOrNull: e.value,
          },
          lowStock: ints(j['lowStock']),
          inventory: ints(j['inventory']),
        );
      }));

  @override
  Future<Result<List<WheelAuditEntry>>> audit(AppUser actor, String familyId) =>
      _run(() => _get('wheel/families/$familyId/audit', (d) => [for (final j in _l(d)) WheelAuditEntry.fromJson(j)]));

  @override
  Future<Result<List<ExtraSpin>>> pointsTransactions(AppUser actor, String familyId) =>
      _run(() => _get('wheel/families/$familyId/points-transactions', (d) => [for (final j in _l(d)) ExtraSpin.fromJson(j)]));
}
