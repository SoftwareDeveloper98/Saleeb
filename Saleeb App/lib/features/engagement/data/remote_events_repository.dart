import 'package:dio/dio.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/engagement/domain/engagement_domain.dart';
import 'package:saleeb_app/features/management/domain/management_domain.dart';
import 'package:saleeb_app/features/rewards/domain/entities/reward.dart';

/// Shared HTTP + mapping for the two event repositories.
class _EventsApi {
  _EventsApi(this.dio, this.familyId, this.myId);

  final Dio dio;
  final String? Function() familyId;
  final String? Function() myId;

  String get base => 'families/${familyId()}/events';

  Future<Result<T>> run<T>(Future<T> Function() body) async {
    if (familyId() == null) return const Result.err(NotFoundFailure('family'));
    try {
      return Result.ok(await body());
    } on _Missing {
      return const Result.err(NotFoundFailure('event'));
    } on Object catch (e) {
      return Result.err(apiFailure(e, business: (api) => switch (api.code) {
            'event_full' => const ValidationFailure('events.err.full'),
            'capacity_too_low' => const ValidationFailure('events.err.capacityLow'),
            'already_registered' => const ValidationFailure('events.err.already'),
            'event_archived' => const ValidationFailure('events.err.archived'),
            _ => null,
          }));
    }
  }

  static DateTime _dt(Object? v) => DateTime.tryParse('$v')?.toUtc() ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);

  Future<List<Map<String, dynamic>>> all(String path) async {
    final out = <Map<String, dynamic>>[];
    for (var page = 1; page <= 50; page++) {
      final d = (await dio.get<Map<String, dynamic>>(path, queryParameters: {'page': page, 'pageSize': 100})).data!;
      out.addAll([for (final e in (d['items'] as List)) (e as Map).cast<String, dynamic>()]);
      if (d['hasNext'] != true) break;
    }
    return out;
  }

  Future<Map<String, dynamic>> one(String id) async {
    final row = (await all(base)).where((e) => '${e['id']}' == id).firstOrNull;
    if (row == null) throw const _Missing();
    return row;
  }

  /// The API gives a registration count and whether *I* am registered, not the
  /// list of ids, so the list holds my id plus anonymous placeholders.
  EventItem item(Map<String, dynamic> j) {
    final n = (j['registered'] as num?)?.toInt() ?? 0;
    final mine = j['registeredByMe'] == true;
    final me = myId();
    final ids = <String>[if (mine && me != null) me, for (var i = mine ? 1 : 0; i < n; i++) '#$i'];
    return EventItem(
      id: '${j['id']}',
      type: 'event',
      title: '${j['title']}',
      description: '${j['description'] ?? ''}',
      startsAt: _dt(j['startsAt']),
      location: '${j['location'] ?? ''}',
      capacity: (j['capacity'] as num?)?.toInt() ?? 0,
      attendeeIds: ids,
      allDay: false,
      titleEn: '${j['titleEn'] ?? ''}',
      descriptionEn: '${j['descriptionEn'] ?? ''}',
      locationEn: '${j['locationEn'] ?? ''}',
    );
  }

  ManagedEvent managed(Map<String, dynamic> j) {
    final i = item(j);
    return ManagedEvent(id: i.id, type: 'event', title: i.title, description: i.description, location: i.location, startsAt: i.startsAt, capacity: i.capacity, registered: i.attendeeIds, attended: [for (var k = 0; k < ((j['attended'] as num?)?.toInt() ?? 0); k++) '#a$k'], published: j['published'] == true, archived: j['archived'] == true, image: j['image'] as String?, titleEn: i.titleEn, descriptionEn: i.descriptionEn, locationEn: i.locationEn);
  }
}

class _Missing implements Exception {
  const _Missing();
}

/// Student-facing events against `api/v1/families/{familyId}/events`.
/// The legacy achievements/challenges/spin/offers/reward/redemptions members
/// of [EngagementRepository] use `api/v1/engagement/*` (backed by the
/// gamification and shop tables; `familyId` is optional there).
class RemoteEngagementRepository implements EngagementRepository {
  RemoteEngagementRepository(Dio dio, String? Function() familyId, String? Function() myId) : _a = _EventsApi(dio, familyId, myId);

  final _EventsApi _a;

  Map<String, dynamic> get _legacyQuery {
    final f = _a.familyId();
    return {if (f != null && f.isNotEmpty) 'familyId': f};
  }

  Future<Result<T>> _legacy<T>(Future<T> Function() body) async {
    try {
      return Result.ok(await body());
    } on Object catch (e) {
      return Result.err(apiFailure(e, business: (api) => switch (api.code) {
            'already_spun' => const ValidationFailure('spin.already'),
            'already_completed' => const ValidationFailure('challenge.already'),
            'challenge_ended' => const ValidationFailure('challenges.ended'),
            'not_joined' => const ValidationFailure('challenges.notJoined'),
            _ => null,
          }));
    }
  }

  static Reward _reward(Map<String, dynamic> m) => Reward(
        id: '${m['id']}',
        title: '${m['nameAr'] ?? m['nameEn'] ?? ''}',
        subtitle: '${m['description'] ?? ''}',
        price: (m['price'] as num?)?.toInt() ?? 0,
        oldPrice: (m['originalPrice'] as num?)?.toInt(),
        category: '${m['categoryId'] ?? ''}',
        image: '${m['image'] ?? ''}',
        stock: (m['stock'] as num?)?.toInt() ?? 0,
        enabled: m['status'] == 'active',
        archived: m['status'] == 'archived',
      );

  static Redemption _redemption(Map r) => Redemption(
        id: '${r['id']}',
        reward: _reward((r['reward'] as Map).cast<String, dynamic>()),
        code: '${r['code'] ?? ''}',
        studentId: '${r['studentId'] ?? ''}',
      );

  @override
  Future<Result<List<EventItem>>> events() => _a.run(() async => [for (final e in await _a.all(_a.base)) _a.item(e)]);

  @override
  Future<Result<EventItem>> event(String id) => _a.run(() async => _a.item(await _a.one(id)));

  @override
  Future<Result<EventItem>> toggleRsvp(String userId, String eventId) => _a.run(() async {
        final cur = await _a.one(eventId);
        if (cur['registeredByMe'] == true) {
          await _a.dio.delete<void>('${_a.base}/$eventId/register');
          return _a.item({...cur, 'registeredByMe': false, 'registered': ((cur['registered'] as num).toInt() - 1).clamp(0, 1 << 30)});
        }
        return _a.item((await _a.dio.post<Map<String, dynamic>>('${_a.base}/$eventId/register')).data!);
      });

  @override
  Future<Result<void>> saveEvent({required String actorId, String? id, required String title, required String description, required String location, required DateTime startsAt, required int capacity}) async {
    final r = await RemoteEventAdminRepository._(_a).save(null, EventDraft(id: id, title: title, description: description, location: location, startsAt: startsAt, capacity: capacity));
    return r.isErr ? Result.err(r.failureOrNull!) : const Result.ok(null);
  }

  @override
  Future<Result<void>> deleteEvent(String actorId, String id) => RemoteEventAdminRepository._(_a).delete(null, id);

  @override
  Future<Result<List<Achievement>>> achievements(String userId) => _legacy(() async {
        final rows = (await _a.dio.get<List<dynamic>>('engagement/achievements', queryParameters: _legacyQuery)).data!;
        return [
          for (final r in rows.cast<Map>())
            Achievement(
              id: '${r['id']}',
              title: '${r['title'] ?? ''}',
              description: '${r['description'] ?? ''}',
              icon: '${r['icon'] ?? ''}',
              stafro: (r['stafro'] as num?)?.toInt() ?? 0,
              unlocked: r['unlocked'] == true,
            ),
        ];
      });

  @override
  Future<Result<List<Challenge>>> challenges(String userId) => _legacy(() async {
        final rows = (await _a.dio.get<List<dynamic>>('engagement/challenges', queryParameters: _legacyQuery)).data!;
        return [
          for (final r in rows.cast<Map>())
            Challenge(
              id: '${r['id']}',
              title: '${r['title'] ?? ''}',
              description: '${r['description'] ?? ''}',
              rewardStafro: (r['rewardStafro'] as num?)?.toInt() ?? 0,
              endsAt: _EventsApi._dt(r['endsAt']),
              joined: r['joined'] == true,
              completed: r['completed'] == true,
            ),
        ];
      });

  @override
  Future<Result<void>> joinChallenge(String userId, String challengeId) => _legacy<void>(() async {
        await _a.dio.post<void>('engagement/challenges/$challengeId/join');
      });

  @override
  Future<Result<void>> completeChallenge(String userId, String challengeId) => _legacy<void>(() async {
        await _a.dio.post<Map<String, dynamic>>('engagement/challenges/$challengeId/complete');
      });

  @override
  Future<Result<SpinStatus>> spinStatus(String userId) => _legacy(() async {
        final r = (await _a.dio.get<Map<String, dynamic>>('engagement/spin/status', queryParameters: _legacyQuery)).data!;
        return SpinStatus(
          segments: [for (final e in (r['segments'] as List? ?? const [])) (e as num).toInt()],
          canSpin: r['canSpin'] == true,
          nextAt: r['nextAt'] == null ? null : _EventsApi._dt(r['nextAt']),
        );
      });

  @override
  Future<Result<SpinResult>> spin(String userId) => _legacy(() async {
        final r = (await _a.dio.post<Map<String, dynamic>>('engagement/spin', queryParameters: _legacyQuery)).data!;
        return SpinResult(segmentIndex: (r['segmentIndex'] as num).toInt(), points: (r['points'] as num).toInt());
      });

  @override
  Future<Result<List<Offer>>> offers() => _legacy(() async {
        final rows = (await _a.dio.get<List<dynamic>>('engagement/offers', queryParameters: _legacyQuery)).data!;
        return [
          for (final r in rows.cast<Map>())
            Offer(
              id: '${r['id']}',
              title: '${r['title'] ?? ''}',
              reward: _reward((r['reward'] as Map).cast<String, dynamic>()),
              discountPercent: (r['discountPercent'] as num?)?.toInt() ?? 0,
              endsAt: _EventsApi._dt(r['endsAt']),
            ),
        ];
      });

  @override
  Future<Result<Reward>> reward(String id) => _legacy(() async {
        final r = (await _a.dio.get<Map<String, dynamic>>('engagement/rewards/$id', queryParameters: _legacyQuery)).data!;
        return _reward(r);
      });

  @override
  Future<Result<List<Redemption>>> redemptions(String userId) => _legacy(() async {
        final rows = (await _a.dio.get<List<dynamic>>('engagement/redemptions', queryParameters: _legacyQuery)).data!;
        return [for (final r in rows.cast<Map>()) _redemption(r)];
      });

  @override
  Future<Result<Redemption>> redemption(String id) => _legacy(() async {
        final r = (await _a.dio.get<Map<String, dynamic>>('engagement/redemptions/$id', queryParameters: _legacyQuery)).data!;
        return _redemption(r);
      });
}

/// Event management: publish, archive/restore, registrations on behalf of students,
/// attendance, announcements to the registered and the change log.
class RemoteEventAdminRepository implements EventAdminRepository {
  RemoteEventAdminRepository(Dio dio, String? Function() familyId) : _a = _EventsApi(dio, familyId, () => null);
  RemoteEventAdminRepository._(this._a);

  final _EventsApi _a;

  @override
  Future<Result<List<ManagedEvent>>> events(AppUser actor) => _a.run(() async => [for (final e in await _a.all(_a.base)) _a.managed(e)]);

  @override
  Future<Result<ManagedEvent>> save(AppUser? actor, EventDraft d) => _a.run(() async {
        final body = {
          'title': d.title,
          'description': d.description.isEmpty ? null : d.description,
          'location': d.location.isEmpty ? null : d.location,
          if (d.titleEn.isNotEmpty) 'titleEn': d.titleEn,
          if (d.descriptionEn.isNotEmpty) 'descriptionEn': d.descriptionEn,
          if (d.locationEn.isNotEmpty) 'locationEn': d.locationEn,
          'image': d.image,
          'startsAt': d.startsAt.toUtc().toIso8601String(),
          'capacity': d.capacity > 0 ? d.capacity : null,
        };
        final res = d.id == null ? await _a.dio.post<Map<String, dynamic>>(_a.base, data: body) : await _a.dio.put<Map<String, dynamic>>('${_a.base}/${d.id}', data: body);
        return _a.managed(res.data!);
      });

  @override
  Future<Result<void>> setPublished(AppUser actor, String id, bool published) => _a.run(() async {
        await _a.dio.post<void>('${_a.base}/$id/${published ? 'publish' : 'unpublish'}');
      });

  @override
  Future<Result<void>> setArchived(AppUser actor, String id, bool archived) => _a.run(() async {
        await _a.dio.post<void>('${_a.base}/$id/${archived ? 'archive' : 'restore'}');
      });

  @override
  Future<Result<void>> delete(AppUser? actor, String id) => _a.run(() async {
        await _a.dio.delete<void>('${_a.base}/$id');
      });

  @override
  Future<Result<List<EventRegistration>>> registrations(AppUser actor, String id) => _a.run(() async => [
        for (final r in await _a.all('${_a.base}/$id/registrations')) EventRegistration(userId: '${r['userId']}', name: '${r['name']}', attended: r['attended'] == true),
      ]);

  @override
  Future<Result<List<EventRegistration>>> candidates(AppUser actor, String id) => _a.run(() async {
        final rows = (await _a.dio.get<List<dynamic>>('${_a.base}/$id/candidates')).data!;
        return [for (final r in rows) EventRegistration(userId: '${(r as Map)['userId']}', name: '${r['name']}', attended: false)];
      });

  @override
  Future<Result<void>> addRegistration(AppUser actor, String id, String userId) => _a.run(() async {
        await _a.dio.post<void>('${_a.base}/$id/registrations', data: {'userId': userId});
      });

  @override
  Future<Result<void>> removeRegistration(AppUser actor, String id, String userId) => _a.run(() async {
        await _a.dio.delete<void>('${_a.base}/$id/registrations/$userId');
      });

  @override
  Future<Result<void>> setAttended(AppUser actor, String id, String userId, bool attended) => _a.run(() async {
        await _a.dio.put<void>('${_a.base}/$id/registrations/$userId/attended', data: {'attended': attended});
      });

  @override
  Future<Result<int>> announce(AppUser actor, String id, String message) => _a.run(() async {
        final r = (await _a.dio.post<Map<String, dynamic>>('${_a.base}/$id/announce', data: {'message': message})).data!;
        return (r['reached'] as num?)?.toInt() ?? 0;
      });

  @override
  Future<Result<List<EventLogEntry>>> history(AppUser actor, String id) => _a.run(() async {
        final rows = (await _a.dio.get<List<dynamic>>('${_a.base}/$id/history')).data!;
        return [for (final e in rows) EventLogEntry(at: _EventsApi._dt((e as Map)['at']), actorName: '${e['actorName']}', action: '${e['action']}', detail: '${e['detail'] ?? ''}')];
      });
}
